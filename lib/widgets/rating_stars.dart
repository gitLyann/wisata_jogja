import 'package:flutter/material.dart';

/// Menampilkan bintang rating (hanya baca).
class RatingStars extends StatelessWidget {
  final double rating;
  final double size;
  const RatingStars({super.key, required this.rating, this.size = 18});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final pos = i + 1;
        IconData icon;
        if (rating >= pos) {
          icon = Icons.star;
        } else if (rating >= pos - 0.5) {
          icon = Icons.star_half;
        } else {
          icon = Icons.star_border;
        }
        return Icon(icon, size: size, color: Colors.amber);
      }),
    );
  }
}

/// Memilih rating 1-5 (dipakai di form ulasan).
class RatingPicker extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;
  const RatingPicker({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      children: List.generate(5, (i) {
        final pos = i + 1;
        return IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: () => onChanged(pos),
          icon: Icon(pos <= value ? Icons.star : Icons.star_border, color: Colors.amber, size: 32),
        );
      }),
    );
  }
}
