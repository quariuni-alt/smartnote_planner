import 'package:material_ui/material_ui.dart';

import '../../../core/sync/sync_service.dart';
import '../../auth/data/auth_service.dart';
import '../data/note_repository.dart';
import '../domain/note_item.dart';
import 'note_form_screen.dart';

class NotesTab extends StatefulWidget {
  const NotesTab({super.key});
  @override
  State<NotesTab> createState() => _NotesTabState();
}

class _NotesTabState extends State<NotesTab> {
  final _search = TextEditingController();
  String? _color;
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<List<NoteItem>> _load() async {
    final uid = AuthService.instance.currentUser?.uid;
    if (uid == null) return [];
    final all = await NoteRepository().search(
      userId: uid,
      keyword: _search.text,
    );
    return _color == null
        ? all
        : all.where((note) => note.colorHex.toUpperCase() == _color).toList();
  }

  Future<void> _open(NoteItem? note) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => NoteFormScreen(initialNote: note)),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: SyncService.instance.dataRevision,
    builder: (context, _) => Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Ghi chú',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: 'Tìm kiếm ghi chú theo từ khóa...',
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _search.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.clear),
                    ),
              filled: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        SizedBox(
          height: 58,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            children: [
              ChoiceChip(
                label: const Text('Tất cả'),
                selected: _color == null,
                onSelected: (_) => setState(() => _color = null),
              ),
              const SizedBox(width: 8),
              for (final color in noteColors)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _color = color),
                    child: CircleAvatar(
                      radius: 17,
                      backgroundColor: noteColor(color),
                      child: _color == color
                          ? const Icon(Icons.check, size: 18)
                          : null,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<List<NoteItem>>(
            future: _load(),
            builder: (context, snapshot) {
              final notes = snapshot.data ?? [];
              final pinned = notes.where((note) => note.isPinned).toList();
              final others = notes.where((note) => !note.isPinned).toList();
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              if (notes.isEmpty) {
                return const Center(child: Text('Chưa có ghi chú nào'));
              }
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                children: [
                  if (pinned.isNotEmpty) ...[
                    const Padding(
                      padding: EdgeInsets.all(8),
                      child: Text(
                        '📌 Đã ghim',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    ...pinned.map(_card),
                    const Padding(
                      padding: EdgeInsets.all(8),
                      child: Text(
                        'Ghi chú khác',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                  ...others.map(_card),
                ],
              );
            },
          ),
        ),
        Align(
          alignment: Alignment.bottomRight,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: FloatingActionButton.extended(
              heroTag: 'notes_fab',
              onPressed: () => _open(null),
              icon: const Icon(Icons.edit_note_rounded),
              label: const Text('Ghi chú mới'),
            ),
          ),
        ),
      ],
    ),
  );
  Widget _card(NoteItem note) => Card(
    color: noteColor(note.colorHex),
    child: ListTile(
      onTap: () => _open(note),
      title: Text(
        note.title,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: Text(
        '${note.content}\n${note.updatedAt.day.toString().padLeft(2, '0')}/${note.updatedAt.month.toString().padLeft(2, '0')}/${note.updatedAt.year}',
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
      ),
      isThreeLine: true,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: note.isPinned ? 'Bỏ ghim' : 'Ghim',
            onPressed: () async {
              await NoteRepository().setPinned(
                id: note.id,
                isPinned: !note.isPinned,
              );
              await SyncService.instance.syncNow();
              setState(() {});
            },
            icon: Icon(
              note.isPinned ? Icons.push_pin : Icons.push_pin_outlined,
            ),
          ),
          IconButton(
            tooltip: 'Xóa',
            onPressed: () async {
              final confirm = await showDialog<bool>(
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
              if (confirm != true || !mounted) return;
              await NoteRepository().delete(note.id);
              await SyncService.instance.syncNow();
              setState(() {});
            },
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
    ),
  );
}
