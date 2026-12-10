import 'package:flutter/material.dart';
import '../models/wishlist_item.dart';
import '../utils/helpers.dart';

/// Membuka sheet edit catatan, tanggal rencana, dan status dikunjungi.
/// Mengembalikan WishlistItem baru, atau null bila dibatalkan.
Future<WishlistItem?> showWishlistEditSheet(
  BuildContext context, {
  required WishlistItem item,
  required String title,
}) {
  return showModalBottomSheet<WishlistItem>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => WishlistEditSheet(item: item, title: title),
  );
}

class WishlistEditSheet extends StatefulWidget {
  final WishlistItem item;
  final String title;
  const WishlistEditSheet({super.key, required this.item, required this.title});

  @override
  State<WishlistEditSheet> createState() => _WishlistEditSheetState();
}

class _WishlistEditSheetState extends State<WishlistEditSheet> {
  late final TextEditingController _note;
  DateTime? _planned;
  late bool _visited;

  @override
  void initState() {
    super.initState();
    _note = TextEditingController(text: widget.item.note);
    _visited = widget.item.visited;
    if (widget.item.plannedAt > 0) {
      _planned = DateTime.fromMillisecondsSinceEpoch(widget.item.plannedAt);
    }
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _planned ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) setState(() => _planned = picked);
  }

  void _save() {
    Navigator.pop(
      context,
      widget.item.copyWith(
        visited: _visited,
        note: _note.text.trim(),
        plannedAt: _planned?.millisecondsSinceEpoch ?? 0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(widget.title,
                  style: theme.textTheme.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 12),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _visited,
                onChanged: (v) => setState(() => _visited = v ?? false),
                title: const Text('Sudah dikunjungi'),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickDate,
                      icon: const Icon(Icons.event),
                      label: Text(
                        _planned == null
                            ? 'Pilih tanggal rencana'
                            : 'Rencana: ${formatDate(_planned!.millisecondsSinceEpoch)}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  if (_planned != null)
                    IconButton(
                      tooltip: 'Hapus tanggal',
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() => _planned = null),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _note,
                maxLines: 3,
                maxLength: 200,
                decoration: const InputDecoration(
                  labelText: 'Catatan pribadi',
                  hintText: 'Mis. berangkat pagi, bawa kamera',
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.save),
                  label: const Text('Simpan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
