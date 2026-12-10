import 'package:flutter/material.dart';
import '../models/destination.dart';
import '../utils/helpers.dart';
import 'destination_image.dart';

/// Baris destinasi untuk ListView (mode daftar & halaman wishlist).
class DestinationListTile extends StatelessWidget {
  final Destination destination;
  final VoidCallback onTap;
  final Widget? trailing;
  final String? distanceLabel;

  const DestinationListTile({
    super.key,
    required this.destination,
    required this.onTap,
    this.trailing,
    this.distanceLabel,
  });

  @override
  Widget build(BuildContext context) {
    final d = destination;
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: InkWell(
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            DestinationImage(imageUrl: d.imageUrl, category: d.category, width: 96, height: 96),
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
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.star, size: 15, color: Colors.amber),
                          Text(d.reviewCount == 0 ? ' -' : ' ${d.rating.toStringAsFixed(1)}',
                              style: theme.textTheme.bodySmall),
                        ]),
                        Text(formatRupiah(d.ticketPrice), style: theme.textTheme.bodySmall),
                        if (distanceLabel != null)
                          Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.near_me, size: 14),
                            Text(' $distanceLabel', style: theme.textTheme.bodySmall),
                          ]),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}
