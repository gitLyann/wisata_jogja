import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Jenis ukuran layar mengikuti panduan "window size class" Material 3.
///
/// - compact  : < 600 dp  -> HP posisi tegak (portrait)
/// - medium   : 600-839 dp -> tablet kecil / HP posisi miring (landscape)
/// - expanded : >= 840 dp  -> tablet besar / tablet landscape
enum ScreenType { compact, medium, expanded }

class Breakpoints {
  Breakpoints._();
  static const double medium = 600;
  static const double expanded = 840;

  static ScreenType of(double width) {
    if (width >= expanded) return ScreenType.expanded;
    if (width >= medium) return ScreenType.medium;
    return ScreenType.compact;
  }
}

/// Helper responsif yang bisa dipanggil langsung dari `context`.
/// Contoh: `context.isCompact`, `context.responsive(compact: 1, expanded: 3)`.
extension ResponsiveContext on BuildContext {
  Size get screenSize => MediaQuery.sizeOf(this);

  ScreenType get screenType => Breakpoints.of(screenSize.width);
  bool get isCompact => screenType == ScreenType.compact;
  bool get isMedium => screenType == ScreenType.medium;
  bool get isExpanded => screenType == ScreenType.expanded;

  bool get isLandscape => MediaQuery.orientationOf(this) == Orientation.landscape;

  /// Layar lebar (tablet / landscape): navigasi memakai NavigationRail.
  bool get useNavigationRail => !isCompact;

  /// Layout dua panel (mis. gambar di kiri, isi di kanan) dipakai bila layar
  /// cukup lebar, atau HP dalam posisi landscape.
  bool get useTwoPane => isExpanded || (isMedium && isLandscape);

  /// Memilih nilai sesuai ukuran layar. Nilai yang tidak diisi akan
  /// memakai nilai dari ukuran yang lebih kecil.
  T responsive<T>({required T compact, T? medium, T? expanded}) {
    switch (screenType) {
      case ScreenType.expanded:
        return expanded ?? medium ?? compact;
      case ScreenType.medium:
        return medium ?? compact;
      case ScreenType.compact:
        return compact;
    }
  }

  /// Jarak tepi halaman (kiri-kanan) yang menyesuaikan lebar layar.
  double get pagePadding => responsive(compact: 12.0, medium: 20.0, expanded: 24.0);

  /// Tinggi bottom sheet yang aman di semua orientasi.
  /// - Portrait: [fraction] dari tinggi layar (mis. 0.75).
  /// - Landscape (layar pendek): hampir setinggi layar agar isi tetap terlihat.
  /// Selalu dikurangi tinggi keyboard, sehingga sheet tidak terpotong
  /// saat keyboard muncul.
  double sheetHeight([double fraction = 0.75]) {
    final mq = MediaQuery.of(this);
    final available = mq.size.height - mq.viewInsets.bottom - mq.padding.top - 24;
    final wanted = mq.size.height * (isLandscape ? 0.92 : fraction);
    return math.max(160.0, math.min(wanted, available));
  }

  /// Faktor skala teks sistem (dibatasi 1.0 - 2.0) untuk menghitung tinggi item.
  double get textScale => MediaQuery.textScalerOf(this).scale(1.0).clamp(1.0, 2.0).toDouble();
}

/// Menaruh konten di tengah dengan lebar maksimum, agar tidak terlalu
/// melebar di tablet. Pengganti pola `Center(ConstrainedBox(...))`.
class ResponsiveCenter extends StatelessWidget {
  final double maxWidth;
  final Widget child;

  const ResponsiveCenter({super.key, this.maxWidth = 720, required this.child});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Daftar yang otomatis menjadi beberapa kolom di layar lebar.
///
/// Berbeda dengan GridView, tinggi tiap item boleh berbeda-beda (mengikuti
/// isinya), sehingga cocok untuk kartu berisi teks yang panjangnya bervariasi.
/// Item tetap dibangun secara lazy per baris.
class AdaptiveColumnsList extends StatelessWidget {
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  /// Lebar minimum satu kolom. Jumlah kolom = lebar tersedia / lebar ini.
  final double minItemWidth;
  final int maxColumns;
  final EdgeInsetsGeometry? padding;
  final double spacing;
  final ScrollPhysics? physics;

  const AdaptiveColumnsList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.minItemWidth = 380,
    this.maxColumns = 3,
    this.padding,
    this.spacing = 12,
    this.physics,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final resolved = (padding ?? EdgeInsets.zero).resolve(Directionality.of(context));
        final usable = box.maxWidth - resolved.horizontal;
        final columns =
            ((usable + spacing) / (minItemWidth + spacing)).floor().clamp(1, maxColumns);

        if (columns == 1) {
          return ListView.builder(
            physics: physics,
            padding: padding,
            itemCount: itemCount,
            itemBuilder: itemBuilder,
          );
        }

        final rows = (itemCount / columns).ceil();
        return ListView.builder(
          physics: physics,
          padding: padding,
          itemCount: rows,
          itemBuilder: (context, row) {
            final children = <Widget>[];
            for (var c = 0; c < columns; c++) {
              final i = row * columns + c;
              if (c > 0) children.add(SizedBox(width: spacing));
              children.add(Expanded(
                child: i < itemCount ? itemBuilder(context, i) : const SizedBox.shrink(),
              ));
            }
            return Row(crossAxisAlignment: CrossAxisAlignment.start, children: children);
          },
        );
      },
    );
  }
}

/// Menghitung jumlah kolom grid dan tinggi kartu dari lebar yang tersedia,
/// supaya proporsi gambar di kartu tetap sama di layar kecil maupun besar.
class GridMetrics {
  final int columns;
  final double itemExtent;

  const GridMetrics(this.columns, this.itemExtent);

  factory GridMetrics.compute({
    required double width,
    required double maxItemWidth,
    required double spacing,
    required double imageAspect, // tinggi gambar / lebar kartu
    required double footerHeight, // tinggi bagian teks di bawah gambar
    int minColumns = 2,
    int maxColumns = 6,
  }) {
    final columns = math
        .max(minColumns, ((width + spacing) / (maxItemWidth + spacing)).ceil())
        .clamp(minColumns, maxColumns);
    final itemWidth = (width - spacing * (columns - 1)) / columns;
    return GridMetrics(columns, itemWidth * imageAspect + footerHeight);
  }
}
