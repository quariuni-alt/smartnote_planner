import 'package:material_ui/material_ui.dart';

import '../../../core/database/database_tables.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/sync/sync_service.dart';
import '../../auth/data/auth_service.dart';
import '../../auth/data/user_repository.dart';
import '../data/schedule_repository.dart';
import '../domain/schedule_item.dart';

class ScheduleFormScreen extends StatefulWidget {
  const ScheduleFormScreen({super.key, this.initialItem, this.initialDate});
  final ScheduleItem? initialItem;
  final DateTime? initialDate;
  @override
  State<ScheduleFormScreen> createState() => _ScheduleFormScreenState();
}

class _ScheduleFormScreenState extends State<ScheduleFormScreen> {
  final _key = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late DateTime _date;
  late TimeOfDay _time;
  late bool _reminder;
  late int _minutes;
  bool _saving = false;
  static const _choices = [0, 5, 15, 30, 60, 1440];
  @override
  void initState() {
    super.initState();
    final item = widget.initialItem;
    _title = TextEditingController(text: item?.title ?? '');
    _description = TextEditingController(text: item?.description ?? '');
    _date = item?.scheduledAt ?? widget.initialDate ?? DateTime.now();
    _time = item == null
        ? TimeOfDay.now()
        : TimeOfDay.fromDateTime(item.scheduledAt);
    _reminder = item?.reminderEnabled ?? true;
    _minutes = item?.reminderMinutesBefore ?? 15;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    final user = AuthService.instance.currentUser;
    if (user == null) return;
    setState(() => _saving = true);
    final now = DateTime.now();
    await UserRepository().upsertUser(user);
    final item = ScheduleItem(
      id: widget.initialItem?.id ?? '${user.uid}_${now.microsecondsSinceEpoch}',
      userId: user.uid,
      title: _title.text.trim(),
      description: _description.text.trim(),
      scheduledAt: DateTime(
        _date.year,
        _date.month,
        _date.day,
        _time.hour,
        _time.minute,
      ),
      reminderEnabled: _reminder,
      reminderMinutesBefore: _minutes,
      isCompleted: widget.initialItem?.isCompleted ?? false,
      createdAt: widget.initialItem?.createdAt ?? now,
      updatedAt: now,
      syncStatus: SyncStatus.pending,
    );
    await ScheduleRepository().save(item);
    if (_reminder) {
      await NotificationService.instance.scheduleReminder(item);
    } else {
      await NotificationService.instance.cancelReminder(item.id);
    }
    await SyncService.instance.syncNow();
    if (mounted) Navigator.pop(context, true);
  }

  Future<void> _delete() async {
    final item = widget.initialItem;
    if (item == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa công việc?'),
        content: const Text('Công việc sẽ được xóa khỏi lịch trình.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await ScheduleRepository().delete(item.id);
    await NotificationService.instance.cancelReminder(item.id);
    await SyncService.instance.syncNow();
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.initialItem == null ? 'Thêm công việc' : 'Chỉnh sửa công việc',
      ),
      actions: [
        if (widget.initialItem != null)
          IconButton(
            tooltip: 'Xóa',
            onPressed: _delete,
            icon: const Icon(Icons.delete_outline_rounded),
          ),
      ],
    ),
    body: Form(
      key: _key,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextFormField(
            controller: _title,
            decoration: const InputDecoration(
              labelText: 'Tiêu đề công việc',
              border: OutlineInputBorder(),
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Vui lòng nhập tiêu đề'
                : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _description,
            minLines: 3,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Mô tả / Ghi chú thêm',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.calendar_month),
              title: const Text('Ngày thực hiện'),
              subtitle: Text(
                '${_date.day.toString().padLeft(2, '0')}/${_date.month.toString().padLeft(2, '0')}/${_date.year}',
              ),
              onTap: () async {
                final value = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                );
                if (value != null) setState(() => _date = value);
              },
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.schedule),
              title: const Text('Giờ hẹn'),
              subtitle: Text(_time.format(context)),
              onTap: () async {
                final value = await showTimePicker(
                  context: context,
                  initialTime: _time,
                );
                if (value != null) setState(() => _time = value);
              },
            ),
          ),
          SwitchListTile(
            title: const Text('Nhắc nhở trên thiết bị'),
            value: _reminder,
            onChanged: (value) => setState(() => _reminder = value),
          ),
          if (_reminder)
            Wrap(
              spacing: 8,
              children: [
                for (final value in _choices)
                  ChoiceChip(
                    label: Text(switch (value) {
                      0 => 'Đúng giờ (0p)',
                      60 => '1 giờ',
                      1440 => '1 ngày',
                      _ => '$value phút',
                    }),
                    selected: _minutes == value,
                    onSelected: (_) => setState(() => _minutes = value),
                  ),
              ],
            ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.save_rounded),
            label: Text(_saving ? 'Đang lưu…' : 'Lưu công việc'),
          ),
        ],
      ),
    ),
  );
}
