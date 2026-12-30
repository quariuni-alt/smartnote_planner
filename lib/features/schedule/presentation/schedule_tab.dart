import 'package:material_ui/material_ui.dart';

import '../../../core/database/database_tables.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/sync/sync_service.dart';
import '../../auth/data/auth_service.dart';
import '../data/schedule_repository.dart';
import '../domain/schedule_item.dart';
import 'schedule_form_screen.dart';

class ScheduleTab extends StatefulWidget {
  const ScheduleTab({super.key});
  @override
  State<ScheduleTab> createState() => _ScheduleTabState();
}

class _ScheduleTabState extends State<ScheduleTab> {
  DateTime _selected = DateTime.now();
  bool _week = false;
  int _filter = 0;
  Future<List<ScheduleItem>> _load() async {
    final uid = AuthService.instance.currentUser?.uid;
    if (uid == null) return [];
    final start = DateTime(_selected.year, _selected.month, _selected.day);
    if (!_week) {
      return ScheduleRepository().getByDateRange(
        userId: uid,
        start: start,
        end: start
            .add(const Duration(days: 1))
            .subtract(const Duration(milliseconds: 1)),
      );
    }
    final monday = start.subtract(Duration(days: start.weekday - 1));
    return ScheduleRepository().getByDateRange(
      userId: uid,
      start: monday,
      end: monday
          .add(const Duration(days: 7))
          .subtract(const Duration(milliseconds: 1)),
    );
  }

  DateTime _monday(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return day.subtract(Duration(days: day.weekday - 1));
  }

  Future<void> _open(ScheduleItem? item) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ScheduleFormScreen(initialItem: item, initialDate: _selected),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: SyncService.instance.dataRevision,
    builder: (context, _) => Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lịch trình',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Tháng ${_selected.month}, ${_selected.year}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _selected = DateTime.now()),
                child: const Text('Hôm nay'),
              ),
              IconButton(
                onPressed: () => setState(
                  () => _selected = _selected.subtract(const Duration(days: 7)),
                ),
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                onPressed: () => setState(
                  () => _selected = _selected.add(const Duration(days: 7)),
                ),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 92,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: 7,
            itemBuilder: (context, index) {
              final day = _monday(_selected).add(Duration(days: index));
              final selected =
                  day.year == _selected.year &&
                  day.month == _selected.month &&
                  day.day == _selected.day;
              final uid = AuthService.instance.currentUser?.uid;
              final dayStart = DateTime(day.year, day.month, day.day);
              final tasks = uid == null
                  ? Future.value(<ScheduleItem>[])
                  : ScheduleRepository().getByDateRange(
                      userId: uid,
                      start: dayStart,
                      end: dayStart
                          .add(const Duration(days: 1))
                          .subtract(const Duration(milliseconds: 1)),
                    );
              return FutureBuilder<List<ScheduleItem>>(
                future: tasks,
                builder: (context, snapshot) {
                  final hasTasks = snapshot.data?.isNotEmpty ?? false;
                  return GestureDetector(
                    onTap: () => setState(() => _selected = day),
                    child: Container(
                      width: 48,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: selected
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'][index],
                            style: TextStyle(
                              color: selected ? Colors.white : null,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${day.day}',
                            style: TextStyle(
                              color: selected ? Colors.white : null,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (hasTasks ||
                              (day.day == DateTime.now().day &&
                                  day.month == DateTime.now().month))
                            Container(
                              width: 4,
                              height: 4,
                              margin: const EdgeInsets.only(top: 3),
                              decoration: BoxDecoration(
                                color: selected
                                    ? Colors.white
                                    : Theme.of(context).colorScheme.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('Trong ngày'),
                selected: !_week,
                onSelected: (_) => setState(() => _week = false),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Cả tuần'),
                selected: _week,
                onSelected: (_) => setState(() => _week = true),
              ),
              const SizedBox(width: 12),
              ...['Tất cả', 'Chưa xong', 'Đã xong'].asMap().entries.map(
                (e) => Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FilterChip(
                    label: Text(e.value),
                    selected: _filter == e.key,
                    onSelected: (_) => setState(() => _filter = e.key),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<List<ScheduleItem>>(
            future: _load(),
            builder: (context, snapshot) {
              final items = (snapshot.data ?? [])
                  .where(
                    (item) =>
                        _filter == 0 ||
                        (_filter == 1 && !item.isCompleted) ||
                        (_filter == 2 && item.isCompleted),
                  )
                  .toList();
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              if (items.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.event_available_rounded,
                        size: 56,
                        color: Theme.of(context).colorScheme.primary
                            .withValues(alpha: .45),
                      ),
                      const SizedBox(height: 12),
                      const Text('Chưa có công việc nào'),
                    ],
                  ),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  final overdue =
                      !item.isCompleted &&
                      item.scheduledAt.isBefore(DateTime.now());
                  return Card(
                    child: ListTile(
                      leading: Checkbox(
                        value: item.isCompleted,
                        onChanged: (value) async {
                          await ScheduleRepository().setCompleted(
                            id: item.id,
                            isCompleted: value ?? false,
                          );
                          final updated = item.copyWith(
                            isCompleted: value ?? false,
                            updatedAt: DateTime.now(),
                            syncStatus: SyncStatus.pending,
                          );
                          if (updated.isCompleted) {
                            await NotificationService.instance.cancelReminder(
                              item.id,
                            );
                          } else {
                            await NotificationService.instance.scheduleReminder(
                              updated,
                            );
                          }
                          await SyncService.instance.syncNow();
                          setState(() {});
                        },
                      ),
                      title: Text(
                        item.title,
                        style: TextStyle(
                          decoration: item.isCompleted
                              ? TextDecoration.lineThrough
                              : null,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_week ? '${item.scheduledAt.day.toString().padLeft(2, '0')}/${item.scheduledAt.month.toString().padLeft(2, '0')} · ' : ''}${TimeOfDay.fromDateTime(item.scheduledAt).format(context)}${item.description.isEmpty ? '' : ' · ${item.description}'}',
                          ),
                          Wrap(
                            spacing: 6,
                            children: [
                              if (overdue)
                                const Chip(
                                  label: Text('Quá hạn'),
                                  visualDensity: VisualDensity.compact,
                                ),
                              if (item.reminderEnabled)
                                Chip(
                                  label: Text(
                                    'Nhắc trước ${item.reminderMinutesBefore}p',
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                              Icon(
                                item.syncStatus == SyncStatus.synced
                                    ? Icons.cloud_done_outlined
                                    : Icons.cloud_upload_outlined,
                                size: 17,
                              ),
                            ],
                          ),
                        ],
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Xóa công việc?'),
                              content: const Text(
                                'Công việc sẽ được xóa khỏi lịch trình.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('Hủy'),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text('Xóa'),
                                ),
                              ],
                            ),
                          );
                          if (confirm != true || !mounted) return;
                          await ScheduleRepository().delete(item.id);
                          await NotificationService.instance.cancelReminder(
                            item.id,
                          );
                          await SyncService.instance.syncNow();
                          setState(() {});
                        },
                      ),
                      onTap: () => _open(item),
                    ),
                  );
                },
              );
            },
          ),
        ),
        Align(
          alignment: Alignment.bottomRight,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: FloatingActionButton.extended(
              heroTag: 'schedule_fab',
              onPressed: () => _open(null),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Thêm việc'),
            ),
          ),
        ),
      ],
    ),
  );
}
