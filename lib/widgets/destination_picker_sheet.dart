import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/destination.dart';
import '../providers/destination_provider.dart';
import '../utils/helpers.dart';
import '../utils/responsive.dart';

/// Memilih satu atau lebih destinasi (wishlist ditampilkan lebih dulu).
/// Mengembalikan List<String> berisi id destinasi yang dipilih.
Future<List<String>?> showDestinationPicker(BuildContext context, {required Set<String> exclude}) {
  return showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => DestinationPickerSheet(exclude: exclude),
  );
}

class DestinationPickerSheet extends StatefulWidget {
  final Set<String> exclude;
  const DestinationPickerSheet({super.key, required this.exclude});

  @override
  State<DestinationPickerSheet> createState() => _DestinationPickerSheetState();
}

class _DestinationPickerSheetState extends State<DestinationPickerSheet> {
  final List<String> _chosen = [];

  Widget _tile(Destination d) {
    return CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      value: _chosen.contains(d.id),
      onChanged: (v) {
        setState(() {
          if (v == true) {
            _chosen.add(d.id);
          } else {
            _chosen.remove(d.id);
          }
        });
      },
      secondary: Icon(categoryIcon(d.category), color: categoryColor(d.category)),
      title: Text(d.name, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text('${d.category} - ${formatRupiah(d.ticketPrice)}'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<DestinationProvider>();
    final theme = Theme.of(context);
    final wishIds = p.wishlistEntries.map((e) => e.destination.id).toSet();
    final wish = p.items.where((d) => wishIds.contains(d.id) && !widget.exclude.contains(d.id));
    final others = p.items.where((d) => !wishIds.contains(d.id) && !widget.exclude.contains(d.id));

    return SizedBox(
      height: context.sheetHeight(0.75), // aman di portrait & landscape
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pilih destinasi', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                children: [
                  if (wish.isNotEmpty) ...[
                    Text('Dari "Ingin Dikunjungi"', style: theme.textTheme.labelLarge),
                    ...wish.map(_tile),
                    const Divider(),
                  ],
                  if (others.isNotEmpty) ...[
                    Text('Destinasi lain', style: theme.textTheme.labelLarge),
                    ...others.map(_tile),
                  ],
                  if (wish.isEmpty && others.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('Tidak ada destinasi lain untuk ditambahkan.')),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _chosen.isEmpty ? null : () => Navigator.pop(context, _chosen),
                child: Text('Tambahkan (${_chosen.length})'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
