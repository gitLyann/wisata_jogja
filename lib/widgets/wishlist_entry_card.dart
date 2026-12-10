import 'package:flutter/material.dart';
import '../providers/destination_provider.dart';
import '../utils/helpers.dart';
import 'destination_image.dart';

/// Kartu wishlist: ringkasan destinasi + status, rencana, catatan, dan aksi cepat.
class WishlistEntryCard extends StatelessWidget {
  final WishlistEntry entry;
  final VoidCallback onTap;
  final VoidCallback onToggleVisited;
  final VoidCallback onEdit;

  const WishlistEntryCard({
    super.key,
    required this.entry,
    required this.onTap,
    required this.onToggleVisited,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final d = entry.destination;
    final w = entry.item;
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onTap,
            child: Row(
              children: [
                DestinationImage(imageUrl: d.imageUrl, category: d.category, width: 88, height: 88),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(d.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 2),
                        Text(d.address,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
          if (w.visited || w.plannedAt > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (w.visited)
                    const Chip(
                      avatar: Icon(Icons.check_circle, size: 16, color: Colors.green),
                      label: Text('Sudah dikunjungi'),
                      visualDensity: VisualDensity.compact,
                    ),
                  if (w.plannedAt > 0)
                    Chip(
                      avatar: const Icon(Icons.event, size: 16),
                      label: Text('Rencana ${formatDate(w.plannedAt)}'),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ),
          if (w.note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.sticky_note_2_outlined, size: 16),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(w.note,
                        maxLines: 3, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
            child: Wrap(
              children: [
                TextButton.icon(
                  onPressed: onToggleVisited,
                  icon: Icon(w.visited ? Icons.undo : Icons.check),
                  label: Text(w.visited ? 'Tandai belum' : 'Tandai dikunjungi'),
                ),
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_note),
                  label: const Text('Catatan & rencana'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
