import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/destination_provider.dart';

Future<void> showFilterSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const FilterSheet(),
  );
}

/// Bottom sheet untuk mengurutkan dan memfilter harga tiket.
class FilterSheet extends StatelessWidget {
  const FilterSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<DestinationProvider>();
    final theme = Theme.of(context);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(child: Text('Urutkan & filter', style: theme.textTheme.titleMedium)),
                TextButton(
                  onPressed: p.hasActiveFilter ? p.resetFilters : null,
                  child: const Text('Reset'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Urutkan berdasarkan', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: SortOption.values
                  .map((o) => ChoiceChip(
                        avatar: o == SortOption.nearest ? const Icon(Icons.near_me, size: 16) : null,
                        label: Text(o.label),
                        selected: p.sort == o,
                        onSelected: (_) =>
                            o == SortOption.nearest ? p.selectNearest() : p.setSort(o),
                      ))
                  .toList(),
            ),
            if (p.locating)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    SizedBox(
                        width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                    SizedBox(width: 8),
                    Text('Mencari lokasi Anda...'),
                  ],
                ),
              ),
            if (p.locationError != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(p.locationError!,
                    style: TextStyle(color: theme.colorScheme.error, fontSize: 12)),
              ),
            const SizedBox(height: 16),
            Text('Harga tiket', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: PriceFilter.values
                  .map((o) => ChoiceChip(
                        label: Text(o.label),
                        selected: p.priceFilter == o,
                        onSelected: (_) => p.setPriceFilter(o),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Tampilkan ${p.filtered.length} destinasi'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
