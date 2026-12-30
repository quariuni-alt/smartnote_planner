import 'package:material_ui/material_ui.dart';

import '../../../core/database/database_tables.dart';
import '../../../core/sync/sync_service.dart';
import '../../auth/data/auth_service.dart';
import '../../auth/data/user_repository.dart';
import '../data/note_repository.dart';
import '../domain/note_item.dart';

const noteColors = [
  '#EEF2FF',
  '#FEF3C7',
  '#DCFCE7',
  '#E0F2FE',
  '#FCE7F3',
  '#FFEDD5',
];
Color noteColor(String hex) =>
    Color(int.parse(hex.substring(1), radix: 16) | 0xFF000000);
String noteColorHex(Color color) =>
    '#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}';

class NoteFormScreen extends StatefulWidget {
  const NoteFormScreen({super.key, this.initialNote});
  final NoteItem? initialNote;
  @override
  State<NoteFormScreen> createState() => _NoteFormScreenState();
}

class _NoteFormScreenState extends State<NoteFormScreen> {
  final _key = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _content;
  late String _color;
  late bool _pinned;
  bool _saving = false;
  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.initialNote?.title ?? '');
    _content = TextEditingController(text: widget.initialNote?.content ?? '');
    _color = widget.initialNote?.colorHex ?? noteColors.first;
    _pinned = widget.initialNote?.isPinned ?? false;
  }

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    final user = AuthService.instance.currentUser;
    if (user == null) return;
    setState(() => _saving = true);
    final now = DateTime.now();
    await UserRepository().upsertUser(user);
    await NoteRepository().save(
      NoteItem(
        id:
            widget.initialNote?.id ??
            '${user.uid}_${now.microsecondsSinceEpoch}',
        userId: user.uid,
        title: _title.text.trim(),
        content: _content.text.trim(),
        colorHex: _color,
        isPinned: _pinned,
        createdAt: widget.initialNote?.createdAt ?? now,
        updatedAt: now,
        syncStatus: SyncStatus.pending,
      ),
    );
    await SyncService.instance.syncNow();
    if (mounted) Navigator.pop(context, true);
  }

  Future<void> _delete() async {
    final note = widget.initialNote;
    if (note == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa ghi chú?'),
        content: const Text('Ghi chú sẽ được xóa khỏi danh sách.'),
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
    await NoteRepository().delete(note.id);
    await SyncService.instance.syncNow();
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.initialNote == null ? 'Ghi chú mới' : 'Chỉnh sửa ghi chú',
      ),
      actions: [
        IconButton(
          tooltip: _pinned ? 'Bỏ ghim' : 'Ghim',
          onPressed: () => setState(() => _pinned = !_pinned),
          icon: Icon(_pinned ? Icons.push_pin : Icons.push_pin_outlined),
        ),
        if (widget.initialNote != null)
          IconButton(
            tooltip: 'Xóa',
            onPressed: _delete,
            icon: const Icon(Icons.delete_outline),
          ),
      ],
    ),
    body: Form(
      key: _key,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: noteColor(_color),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Text(
              'Chọn màu ghi chú',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (final color in noteColors)
                GestureDetector(
                  onTap: () => setState(() => _color = color),
                  child: CircleAvatar(
                    backgroundColor: noteColor(color),
                    child: _color == color
                        ? const Icon(Icons.check, color: Colors.black87)
                        : null,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _title,
            decoration: const InputDecoration(
              labelText: 'Tiêu đề ghi chú',
              border: OutlineInputBorder(),
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Vui lòng nhập tiêu đề'
                : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _content,
            minLines: 10,
            maxLines: 18,
            decoration: InputDecoration(
              labelText: 'Nội dung ghi chú',
              alignLabelWithHint: true,
              filled: true,
              fillColor: noteColor(_color),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.save_rounded),
            label: Text(_saving ? 'Đang lưu…' : 'Lưu ghi chú'),
          ),
        ],
      ),
    ),
  );
}
