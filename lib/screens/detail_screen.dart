import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/app_routes.dart';
import '../models/destination.dart';
import '../models/review.dart';
import '../models/weather.dart';
import '../models/wishlist_item.dart';
import '../providers/auth_provider.dart';
import '../providers/destination_provider.dart';
import '../services/weather_service.dart';
import '../utils/dialogs.dart';
import '../utils/helpers.dart';
import '../utils/responsive.dart';
import '../utils/share_text.dart';
import '../widgets/destination_image.dart';
import '../widgets/rating_stars.dart';
import '../widgets/state_views.dart';
import '../widgets/weather_card.dart';
import '../widgets/wishlist_edit_sheet.dart';

/// Menerima argumen: id destinasi (String). Menampilkan detail, cuaca (REST API),
/// dan ulasan pengguna (Firestore).
class DetailScreen extends StatefulWidget {
  const DetailScreen({super.key});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  final _weatherService = WeatherService();
  final _commentCtrl = TextEditingController();

  String? _id;
  Future<WeatherData>? _weatherFuture;
  Stream<List<Review>>? _reviewsStream;
  int _myRating = 5;
  bool _sending = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_id == null) {
      _id = ModalRoute.of(context)!.settings.arguments as String;
      final prov = context.read<DestinationProvider>();
      final d = prov.byId(_id!);
      if (d != null) _weatherFuture = _weatherService.fetch(d.latitude, d.longitude);
      _reviewsStream = prov.reviewsStream(_id!);
    }
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  void _reloadWeather(Destination d) {
    setState(() => _weatherFuture = _weatherService.fetch(d.latitude, d.longitude));
  }

  Future<void> _edit(Destination d) async {
    final result = await Navigator.pushNamed(context, AppRoutes.form, arguments: d);
    if (!mounted) return;
    if (result is Destination) {
      _reloadWeather(result);
      showSnack(context, 'Perubahan disimpan');
    }
  }

  Future<void> _delete(Destination d) async {
    final ok = await confirmDialog(context,
        title: 'Hapus destinasi',
        message: 'Hapus "${d.name}" beserta semua ulasannya?',
        okLabel: 'Hapus');
    if (!ok || !mounted) return;
    final prov = context.read<DestinationProvider>();
    final nav = Navigator.of(context);
    try {
      await prov.delete(d.id);
      nav.pop('Destinasi dihapus');
    } catch (e) {
      if (mounted) showSnack(context, 'Gagal menghapus: ${friendlyError(e)}');
    }
  }

  Future<void> _toggleWishlist(Destination d) async {
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid == null) return;
    try {
      await context.read<DestinationProvider>().toggleWishlist(uid, d.id);
    } catch (e) {
      if (mounted) showSnack(context, 'Gagal memperbarui wishlist: ${friendlyError(e)}');
    }
  }

  Future<void> _sendReview(Destination d) async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty) {
      showSnack(context, 'Tulis ulasan terlebih dahulu');
      return;
    }
    final auth = context.read<AuthProvider>();
    final prov = context.read<DestinationProvider>();
    setState(() => _sending = true);
    try {
      await prov.addReview(
        d.id,
        Review(
          userId: auth.user?.uid ?? '',
          userName: auth.displayName,
          rating: _myRating,
          comment: text,
          createdAt: DateTime.now().millisecondsSinceEpoch,
        ),
      );
      _commentCtrl.clear();
      if (mounted) showSnack(context, 'Ulasan terkirim');
    } catch (e) {
      if (mounted) showSnack(context, 'Gagal mengirim ulasan: ${friendlyError(e)}');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _deleteReview(Destination d, Review r) async {
    try {
      await context.read<DestinationProvider>().deleteReview(d.id, r.id);
    } catch (e) {
      if (mounted) showSnack(context, 'Gagal menghapus ulasan: ${friendlyError(e)}');
    }
  }

  Future<void> _share(Destination d) async {
    try {
      await shareText(destinationShareText(d), subject: d.name);
    } catch (e) {
      if (mounted) showSnack(context, 'Gagal membagikan: ${friendlyError(e)}');
    }
  }

  Future<void> _openMaps(Destination d) async {
    final uri = Uri.parse(mapsLink(d));
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) showSnack(context, 'Tidak dapat membuka peta di perangkat ini');
    } catch (e) {
      if (mounted) showSnack(context, 'Tidak dapat membuka peta: ${friendlyError(e)}');
    }
  }

  Future<void> _updateItem(WishlistItem item) async {
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid == null) return;
    try {
      await context.read<DestinationProvider>().updateWishlistItem(uid, item);
    } catch (e) {
      if (mounted) showSnack(context, 'Gagal menyimpan: ${friendlyError(e)}');
    }
  }

  Future<void> _editPlan(Destination d, WishlistItem item) async {
    final result = await showWishlistEditSheet(context, item: item, title: d.name);
    if (result != null) await _updateItem(result);
  }

  Widget _buildMyPlan(Destination d, WishlistItem item) {
    final parts = <String>[];
    if (item.plannedAt > 0) parts.add('Rencana: ${formatDate(item.plannedAt)}');
    parts.add(item.note.isEmpty ? 'Belum ada catatan' : item.note);
    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          CheckboxListTile(
            controlAffinity: ListTileControlAffinity.leading,
            value: item.visited,
            onChanged: (v) => _updateItem(item.copyWith(visited: v ?? false)),
            title: const Text('Sudah dikunjungi'),
          ),
          ListTile(
            leading: const Icon(Icons.edit_calendar),
            title: const Text('Rencana & catatan pribadi'),
            subtitle: Text(parts.join('\n'), maxLines: 3, overflow: TextOverflow.ellipsis),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _editPlan(d, item),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<DestinationProvider>();
    final d = prov.byId(_id!);
    if (d == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyView(icon: Icons.search_off, message: 'Destinasi tidak ditemukan'),
      );
    }
    final theme = Theme.of(context);
    final saved = prov.isWishlisted(d.id);
    final myItem = prov.wishlistItemOf(d.id);
    final isAdmin = context.watch<AuthProvider>().isAdmin;

    return Scaffold(
      appBar: AppBar(
        title: Text(d.name, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Bagikan',
            icon: const Icon(Icons.share_outlined),
            onPressed: () => _share(d),
          ),
          IconButton(
            tooltip: 'Ingin dikunjungi',
            icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border),
            onPressed: () => _toggleWishlist(d),
          ),
          if (isAdmin)
            PopupMenuButton<String>(
              onSelected: (v) => v == 'edit' ? _edit(d) : _delete(d),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Ubah')),
                PopupMenuItem(value: 'delete', child: Text('Hapus')),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            // Tablet / HP landscape: dua panel (gambar kiri, info kanan).
            if (context.useTwoPane) {
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1280),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 5, child: _buildHeader(d, theme)),
                      Expanded(
                        flex: 6,
                        child: ListView(children: [_buildInfo(d, theme, saved, myItem)]),
                      ),
                    ],
                  ),
                ),
              );
            }
            // HP portrait: satu kolom, tinggi gambar proporsional dengan lebar layar.
            final width = box.maxWidth.clamp(0.0, 800.0);
            final imageHeight = (width * 0.62).clamp(200.0, 380.0);
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 800),
                child: ListView(
                  children: [
                    _buildHeader(d, theme, height: imageHeight),
                    _buildInfo(d, theme, saved, myItem),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// Gambar utama + nama destinasi. [height] null = mengisi tinggi panel.
  Widget _buildHeader(Destination d, ThemeData theme, {double? height}) {
    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          DestinationImage(imageUrl: d.imageUrl, category: d.category),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Colors.black87],
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 12,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Chip(
                  avatar: Icon(categoryIcon(d.category), size: 16, color: Colors.white),
                  label: Text(d.category, style: const TextStyle(color: Colors.white)),
                  backgroundColor: categoryColor(d.category),
                  side: BorderSide.none,
                  visualDensity: VisualDensity.compact,
                ),
                Text(
                  d.name,
                  style: theme.textTheme.headlineSmall
                      ?.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfo(Destination d, ThemeData theme, bool saved, WishlistItem? myItem) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                RatingStars(rating: d.rating),
                const SizedBox(width: 6),
                Text(d.reviewCount == 0
                    ? 'Belum ada ulasan'
                    : '${d.rating.toStringAsFixed(1)} (${d.reviewCount})'),
              ]),
              Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.confirmation_number_outlined, size: 18),
                const SizedBox(width: 4),
                Text(formatRupiah(d.ticketPrice)),
              ]),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.location_on_outlined, size: 20),
              const SizedBox(width: 6),
              Expanded(child: Text(d.address)),
            ],
          ),
          const SizedBox(height: 16),
          _buildActions(d, saved),
          if (saved && myItem != null) ...[
            const SizedBox(height: 12),
            _buildMyPlan(d, myItem),
          ],
          const SizedBox(height: 20),
          Text('Tentang', style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(d.description.isEmpty ? '-' : d.description),
          const SizedBox(height: 20),
          Text('Cuaca di lokasi', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          _buildWeather(d),
          const SizedBox(height: 24),
          Text('Ulasan pengunjung', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          _buildReviewForm(d),
          const SizedBox(height: 8),
          _buildReviews(d),
        ],
      ),
    );
  }

  /// Tombol aksi: bertumpuk di layar sempit, berdampingan di layar lebar.
  Widget _buildActions(Destination d, bool saved) {
    final wishlistBtn = saved
        ? OutlinedButton.icon(
            onPressed: () => _toggleWishlist(d),
            icon: const Icon(Icons.bookmark),
            label: const Text('Ada di daftar ingin dikunjungi'),
          )
        : FilledButton.icon(
            onPressed: () => _toggleWishlist(d),
            icon: const Icon(Icons.bookmark_add_outlined),
            label: const Text('Tambah ke daftar ingin dikunjungi'),
          );
    final mapsBtn = OutlinedButton.icon(
      onPressed: () => _openMaps(d),
      icon: const Icon(Icons.map_outlined),
      label: const Text('Buka di Google Maps'),
    );
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth >= 560 && context.textScale < 1.3) {
          return Row(
            children: [
              Expanded(child: wishlistBtn),
              const SizedBox(width: 8),
              Expanded(child: mapsBtn),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [wishlistBtn, const SizedBox(height: 8), mapsBtn],
        );
      },
    );
  }

  Widget _buildWeather(Destination d) {
    return FutureBuilder<WeatherData>(
      future: _weatherFuture,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: LoadingView(message: 'Memuat cuaca...'),
          );
        }
        if (snap.hasError) {
          return Card(
            margin: EdgeInsets.zero,
            child: ErrorView(
              message: friendlyError(snap.error!),
              onRetry: () => _reloadWeather(d),
            ),
          );
        }
        if (!snap.hasData) {
          return const Text('Data cuaca tidak tersedia');
        }
        return WeatherCard(data: snap.data!);
      },
    );
  }

  Widget _buildReviewForm(Destination d) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Beri penilaian'),
            RatingPicker(value: _myRating, onChanged: (v) => setState(() => _myRating = v)),
            TextField(
              controller: _commentCtrl,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'Tulis ulasan Anda...'),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: _sending ? null : () => _sendReview(d),
                icon: _sending
                    ? const SizedBox(
                        width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.send),
                label: const Text('Kirim'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviews(Destination d) {
    final uid = context.read<AuthProvider>().user?.uid;
    final isAdmin = context.read<AuthProvider>().isAdmin;
    return StreamBuilder<List<Review>>(
      stream: _reviewsStream,
      builder: (context, snap) {
        if (snap.hasError) {
          return ErrorView(message: 'Gagal memuat ulasan: ${friendlyError(snap.error!)}');
        }
        if (!snap.hasData) {
          return const Padding(padding: EdgeInsets.all(16), child: LoadingView());
        }
        final reviews = snap.data!;
        if (reviews.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: Text('Jadilah yang pertama memberi ulasan.')),
          );
        }
        return Column(
          children: reviews
              .map((r) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      child: Text(r.userName.isNotEmpty ? r.userName[0].toUpperCase() : '?'),
                    ),
                    title: Row(
                      children: [
                        Flexible(child: Text(r.userName, overflow: TextOverflow.ellipsis)),
                        const SizedBox(width: 8),
                        RatingStars(rating: r.rating.toDouble(), size: 14),
                      ],
                    ),
                    subtitle: Text('${r.comment}\n${formatDate(r.createdAt)}'),
                    isThreeLine: true,
                    trailing: (r.userId == uid || isAdmin)
                        ? IconButton(
                            tooltip: 'Hapus ulasan',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _deleteReview(d, r),
                          )
                        : null,
                  ))
              .toList(),
        );
      },
    );
  }
}
