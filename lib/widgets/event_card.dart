import 'package:flutter/material.dart';
import '../models/event_item.dart';
import '../utils/helpers.dart';

/// Kartu event dengan kotak tanggal di sisi kiri.
class EventCard extends StatelessWidget {
  final EventItem event;
  final bool isPast;
  final VoidCallback onTap;

  const EventCard({super.key, required this.event, required this.isPast, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final d = DateTime.fromMillisecondsSinceEpoch(event.startAt);
    final bg = isPast ? theme.colorScheme.surfaceContainerHighest : theme.colorScheme.primaryContainer;
    final fg = isPast ? theme.colorScheme.onSurfaceVariant : theme.colorScheme.onPrimaryContainer;

    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 56,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${d.day}',
                        style: theme.textTheme.headlineSmall
                            ?.copyWith(color: fg, fontWeight: FontWeight.bold)),
                    Text(kMonthShort[d.month - 1],
                        style: theme.textTheme.labelMedium?.copyWith(color: fg)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(event.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.place_outlined, size: 14),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(event.location.isEmpty ? '-' : event.location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isPast
                          ? '${formatDateRange(event.startAt, event.endAt)} (sudah lewat)'
                          : formatDateRange(event.startAt, event.endAt),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
