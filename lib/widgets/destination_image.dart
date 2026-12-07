import 'package:flutter/material.dart';
import '../utils/helpers.dart';

/// Gambar destinasi dari URL, dengan placeholder gradien bila kosong/gagal.
class DestinationImage extends StatelessWidget {
  final String imageUrl;
  final String category;
  final double? width;
  final double? height;

  const DestinationImage({
    super.key,
    required this.imageUrl,
    required this.category,
    this.width,
    this.height,
  });

  Widget _placeholder() {
    final c = categoryColor(category);
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c, c.withAlpha(150)],
        ),
      ),
      child: Center(child: Icon(categoryIcon(category), size: 40, color: Colors.white70)),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (imageUrl.trim().isEmpty) return _placeholder();
    return Image.network(
      imageUrl,
      width: width,
      height: height,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return Container(
          width: width,
          height: height,
          color: Colors.black12,
          alignment: Alignment.center,
          child: const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      },
      errorBuilder: (context, error, stack) => _placeholder(),
    );
  }
}
