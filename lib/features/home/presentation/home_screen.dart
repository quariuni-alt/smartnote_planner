import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/firebase/firebase_bootstrap.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/sync/sync_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/data/auth_service.dart';
import '../../notes/data/note_repository.dart';
import '../../notes/presentation/notes_tab.dart';
import '../../schedule/data/schedule_repository.dart';
import '../../schedule/domain/schedule_item.dart';
import '../../schedule/presentation/schedule_tab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: IndexedStack(
        index: _tab,
        children: [
          const ScheduleTab(),
          const NotesTab(),
          ProfileTab(isActive: _tab == 2),
        ],
      ),
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _tab,
      onDestinationSelected: (index) => setState(() => _tab = index),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.calendar_month_outlined),
          selectedIcon: Icon(Icons.calendar_month_rounded),
          label: 'Lịch trình',
        ),
        NavigationDestination(
          icon: Icon(Icons.sticky_note_2_outlined),
          selectedIcon: Icon(Icons.sticky_note_2_rounded),
          label: 'Ghi chú',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline_rounded),
          selectedIcon: Icon(Icons.person_rounded),
          label: 'Cá nhân',
        ),
      ],
    ),
  );
}

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key, this.isActive = false});
  final bool isActive;
  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  ({ScheduleProgress progress, int notes, int pinned})? _data;
  late final Listenable _syncTrigger = Listenable.merge([
    SyncService.instance,
    SyncService.instance.dataRevision,
  ]);

  @override
  void initState() {
    super.initState();
    _syncTrigger.addListener(_reloadStats);
    _reloadStats();
  }

  @override
  void didUpdateWidget(covariant ProfileTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _reloadStats();
    }
  }

  @override
  void dispose() {
    _syncTrigger.removeListener(_reloadStats);
    super.dispose();
  }

  Future<void> _reloadStats() async {
    final uid = AuthService.instance.currentUser?.uid;
    if (uid == null) return;
    final result = await _stats(uid);
    if (mounted) {
      setState(() => _data = result);
    }
  }

  Future<({ScheduleProgress progress, int notes, int pinned})> _stats(
    String uid,
  ) async {
    final progress = await ScheduleRepository().getProgress(uid);
    final notes = await NoteRepository().getAllByUser(uid);
    return (
      progress: progress,
      notes: notes.length,
      pinned: notes.where((note) => note.isPinned).length,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.currentUser;
    final name = user?.displayName?.trim().isNotEmpty == true
        ? user!.displayName!
        : 'Người dùng';
    return AnimatedBuilder(
      animation: Listenable.merge([
        SyncService.instance,
        SyncService.instance.dataRevision,
      ]),
      builder: (context, _) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Cá nhân', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: Colors.white24,
                  child: Text(
                    name.characters.first.toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        user?.email ?? '',
                        style: const TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        FirebaseBootstrap.isFirebaseReady
                            ? 'Đồng bộ Firebase Cloud'
                            : 'Chế độ Ngoại tuyến (SQLite)',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Thống kê tiến độ',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Builder(
            builder: (context) {
              final data = _data;
              if (data == null) return const LinearProgressIndicator();
              final progress = data.progress;
              return Column(
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${(progress.completionRate * 100).round()}% hoàn thành',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 10),
                          LinearProgressIndicator(
                            value: progress.completionRate,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _stat('Tổng công việc', '${progress.total}'),
                      _stat('Đã hoàn thành', '${progress.completed}'),
                      _stat('Chưa hoàn thành', '${progress.pending}'),
                      _stat(
                        'Ghi chú đã lưu',
                        '${data.notes} · ${data.pinned} ghim',
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Đồng bộ đám mây & Thông báo',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text('Trạng thái: ${_syncLabel(SyncService.instance.state)}'),
                  Text(
                    'Đang chờ đồng bộ: ${SyncService.instance.pendingCount}',
                  ),
                  if (SyncService.instance.lastSyncedAt != null)
                    Text(
                      'Đồng bộ gần nhất: ${TimeOfDay.fromDateTime(SyncService.instance.lastSyncedAt!).format(context)}',
                    ),
                  if (SyncService.instance.lastError != null)
                    Text(
                      SyncService.instance.lastError!,
                      style: const TextStyle(color: AppColors.error),
                    ),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: SyncService.instance.syncNow,
                        child: const Text('Đồng bộ ngay'),
                      ),
                      OutlinedButton(
                        onPressed: () async {
                          await NotificationService.instance
                              .showTestNotification();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Đã gửi thông báo thử nghiệm'),
                              ),
                            );
                          }
                        },
                        child: const Text('Thử thông báo nhắc việc'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Đăng xuất'),
            onPressed: () async {
              await SyncService.instance.stop();
              await AuthService.instance.signOut();
              if (!context.mounted) return;
              Navigator.pushNamedAndRemoveUntil(
                context,
                AppRoutes.welcome,
                (_) => false,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value) => SizedBox(
    width: 155,
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            Text(label),
          ],
        ),
      ),
    ),
  );
  String _syncLabel(SyncStatusState state) => switch (state) {
    SyncStatusState.localOnly => 'Ngoại tuyến',
    SyncStatusState.idle => 'Sẵn sàng',
    SyncStatusState.syncing => 'Đang đồng bộ',
    SyncStatusState.synced => 'Đã đồng bộ',
    SyncStatusState.offline => 'Mất kết nối',
    SyncStatusState.error => 'Có lỗi',
  };
}
