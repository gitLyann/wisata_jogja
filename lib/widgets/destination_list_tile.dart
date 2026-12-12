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
    // Gambar sedikit lebih kecil di HP berlayar sempit (< 360 dp).
    final imageSize = MediaQuery.sizeOf(context).width < 360 ? 80.0 : 96.0;
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: InkWell(
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            DestinationImage(
                imageUrl: d.imageUrl, category: d.category, width: imageSize, height: imageSize),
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
                    // Text.rich (bukan Row) agar teks bisa turun baris di layar
                    // sempit / font besar, tanpa overflow.
                    Wrap(
                      spacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text.rich(
                          TextSpan(children: [
                            const WidgetSpan(
                              alignment: PlaceholderAlignment.middle,
                              child: Icon(Icons.star, size: 15, color: Colors.amber),
                            ),
                            TextSpan(
                                text: d.reviewCount == 0
                                    ? ' -'
                                    : ' ${d.rating.toStringAsFixed(1)}'),
                          ]),
                          style: theme.textTheme.bodySmall,
                        ),
                        Text(formatRupiah(d.ticketPrice), style: theme.textTheme.bodySmall),
                        if (distanceLabel != null)
                          Text.rich(
                            TextSpan(children: [
                              const WidgetSpan(
                                alignment: PlaceholderAlignment.middle,
                                child: Icon(Icons.near_me, size: 14),
                              ),
                              TextSpan(text: ' $distanceLabel'),
                            ]),
                            style: theme.textTheme.bodySmall,
                          ),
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
