import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/auth/data/auth_service.dart';
import '../../features/notes/data/note_repository.dart';
import '../../features/notes/domain/note_item.dart';
import '../../features/schedule/data/schedule_repository.dart';
import '../../features/schedule/domain/schedule_item.dart';
import '../database/database_tables.dart';
import '../firebase/firebase_bootstrap.dart';
import '../notifications/notification_service.dart';

enum SyncStatusState { localOnly, idle, syncing, synced, offline, error }

class SyncService extends ChangeNotifier {
  SyncService._();
  static final SyncService instance = SyncService._();
  SyncStatusState _state = SyncStatusState.localOnly;
  DateTime? _lastSyncedAt;
  int _pendingCount = 0;
  String? _lastError;
  String? _userId;
  StreamSubscription<List<ConnectivityResult>>? _connectivity;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _schedules;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _notes;
  final ValueNotifier<int> dataRevision = ValueNotifier(0);
  SyncStatusState get state => _state;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  int get pendingCount => _pendingCount;
  String? get lastError => _lastError;

  void _setState(SyncStatusState value) {
    _state = value;
    notifyListeners();
  }

  Future<void> refreshPendingCount(String userId) async {
    _userId = userId;
    final schedules = await ScheduleRepository().getPendingSync(userId);
    final notes = await NoteRepository().getPendingSync(userId);
    _pendingCount = schedules.length + notes.length;
    notifyListeners();
  }

  Future<void> startForUser(AppUser user) async {
    _userId = user.uid;
    await stopListeners();
    if (!FirebaseBootstrap.isFirebaseReady) {
      await refreshPendingCount(user.uid);
      _setState(SyncStatusState.localOnly);
      return;
    }
    _connectivity ??= Connectivity().onConnectivityChanged.listen((results) {
      if (results.isNotEmpty &&
          !results.contains(ConnectivityResult.none) &&
          AuthService.instance.currentUser != null) {
        unawaited(syncNow());
      } else {
        _setState(SyncStatusState.offline);
      }
    });
    try {
      final online = await Connectivity().checkConnectivity();
      if (online.isNotEmpty && !online.contains(ConnectivityResult.none)) {
        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'uid': user.uid,
          'email': user.email,
          'displayName': user.displayName,
          'updatedAt': DateTime.now().toUtc().toIso8601String(),
        }, SetOptions(merge: true));
      }
      await syncNow();
      _watchSchedules(user.uid);
      _watchNotes(user.uid);
    } catch (e) {
      _lastError = e.toString();
      _setState(SyncStatusState.error);
    }
  }

  void _watchSchedules(String uid) {
    _schedules = FirebaseFirestore.instance
        .collection(DatabaseTables.schedulesCollectionPath(uid))
        .snapshots()
        .listen(
          (snapshot) async {
            final repo = ScheduleRepository();
            for (final change in snapshot.docChanges) {
              final id = change.doc.id;
              final local = await repo.getById(id);
              if (change.type == DocumentChangeType.removed) {
                if (local?.syncStatus == SyncStatus.synced) {
                  await repo.delete(id, hardDelete: true);
                  await NotificationService.instance.cancelReminder(id);
                  dataRevision.value++;
                }
                continue;
              }
              final remote = ScheduleItem.fromFirestore(id, change.doc.data()!);
              if (local != null &&
                  local.syncStatus != SyncStatus.synced &&
                  local.updatedAt.isAfter(remote.updatedAt)) {
                continue;
              }
              await repo.save(remote);
              await NotificationService.instance.scheduleReminder(remote);
              dataRevision.value++;
            }
            await refreshPendingCount(uid);
          },
          onError: (Object error) {
            _lastError = error.toString();
            _setState(SyncStatusState.error);
          },
        );
  }

  void _watchNotes(String uid) {
    _notes = FirebaseFirestore.instance
        .collection(DatabaseTables.notesCollectionPath(uid))
        .snapshots()
        .listen(
          (snapshot) async {
            final repo = NoteRepository();
            for (final change in snapshot.docChanges) {
              final id = change.doc.id;
              final local = await repo.getById(id);
              if (change.type == DocumentChangeType.removed) {
                if (local?.syncStatus == SyncStatus.synced) {
                  await repo.delete(id, hardDelete: true);
                  dataRevision.value++;
                }
                continue;
              }
              final remote = NoteItem.fromFirestore(id, change.doc.data()!);
              if (local != null &&
                  local.syncStatus != SyncStatus.synced &&
                  local.updatedAt.isAfter(remote.updatedAt)) {
                continue;
              }
              await repo.save(remote);
              dataRevision.value++;
            }
            await refreshPendingCount(uid);
          },
          onError: (Object error) {
            _lastError = error.toString();
            _setState(SyncStatusState.error);
          },
        );
  }

  Future<void> syncNow() async {
    final user = AuthService.instance.currentUser;
    final uid = user?.uid ?? _userId;
    if (uid == null) return;
    if (!FirebaseBootstrap.isFirebaseReady) {
      await refreshPendingCount(uid);
      _setState(SyncStatusState.localOnly);
      return;
    }
    try {
      final connectivity = await Connectivity().checkConnectivity();
      if (connectivity.isEmpty ||
          connectivity.contains(ConnectivityResult.none)) {
        await refreshPendingCount(uid);
        _setState(SyncStatusState.offline);
        return;
      }
    } catch (_) {
      await refreshPendingCount(uid);
      _setState(SyncStatusState.offline);
      return;
    }
    _setState(SyncStatusState.syncing);
    try {
      final db = FirebaseFirestore.instance;
      final sr = ScheduleRepository();
      for (final item in await sr.getPendingSync(uid)) {
        final ref = db
            .collection(DatabaseTables.schedulesCollectionPath(uid))
            .doc(item.id);
        if (item.syncStatus == SyncStatus.deleted) {
          await ref.delete();
          await sr.delete(item.id, hardDelete: true);
        } else {
          await ref.set(item.toFirestore());
          await sr.markSynced(item.id);
        }
      }
      final nr = NoteRepository();
      for (final note in await nr.getPendingSync(uid)) {
        final ref = db
            .collection(DatabaseTables.notesCollectionPath(uid))
            .doc(note.id);
        if (note.syncStatus == SyncStatus.deleted) {
          await ref.delete();
          await nr.delete(note.id, hardDelete: true);
        } else {
          await ref.set(note.toFirestore());
          await nr.markSynced(note.id);
        }
      }
      await refreshPendingCount(uid);
      _lastSyncedAt = DateTime.now();
      _lastError = null;
      _setState(SyncStatusState.synced);
    } catch (e) {
      _lastError = e.toString();
      _setState(SyncStatusState.error);
      await refreshPendingCount(uid);
    }
  }

  Future<void> stopListeners() async {
    await _schedules?.cancel();
    _schedules = null;
    await _notes?.cancel();
    _notes = null;
  }

  Future<void> stop() async {
    await stopListeners();
    await _connectivity?.cancel();
    _connectivity = null;
    _userId = null;
    _setState(
      FirebaseBootstrap.isFirebaseReady
          ? SyncStatusState.idle
          : SyncStatusState.localOnly,
    );
  }
}
