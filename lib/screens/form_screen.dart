import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/destination.dart';
import '../models/geo_place.dart';
import '../providers/auth_provider.dart';
import '../providers/destination_provider.dart';
import '../utils/dialogs.dart';
import '../utils/helpers.dart';
import '../widgets/app_text_field.dart';
import '../widgets/location_search_sheet.dart';
import '../widgets/state_views.dart';

/// Tambah / ubah destinasi. Argumen opsional: Destination (mode ubah).
/// Mengembalikan Destination yang disimpan lewat Navigator.pop.
class FormScreen extends StatefulWidget {
  const FormScreen({super.key});

  @override
  State<FormScreen> createState() => _FormScreenState();
}

class _FormScreenState extends State<FormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _desc = TextEditingController();
  final _lat = TextEditingController();
  final _lon = TextEditingController();
  final _price = TextEditingController(text: '0');
  final _image = TextEditingController();

  Destination? _editing;
  String _category = kCategories.first;
  bool _inited = false;
  bool _saving = false;
  String _placeLabel = '';
  AutovalidateMode _autoValidate = AutovalidateMode.disabled;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_inited) return;
    _inited = true;
    final arg = ModalRoute.of(context)?.settings.arguments;
    if (arg is Destination) {
      _editing = arg;
      _name.text = arg.name;
      _address.text = arg.address;
      _desc.text = arg.description;
      _lat.text = arg.latitude.toString();
      _lon.text = arg.longitude.toString();
      _price.text = arg.ticketPrice.toString();
      _image.text = arg.imageUrl;
      _category = kCategories.contains(arg.category) ? arg.category : kCategories.first;
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _address, _desc, _lat, _lon, _price, _image]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _validateCoord(String? v, String label, double min, double max) {
    final n = parseDouble(v);
    if (n == null) return '$label harus berupa angka';
    if (n < min || n > max) return '$label di luar rentang ($min s/d $max)';
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      setState(() => _autoValidate = AutovalidateMode.onUserInteraction);
      showSnack(context, 'Periksa kembali isian yang ditandai merah');
      return;
    }
    if (parseDouble(_lat.text) == null || parseDouble(_lon.text) == null) {
      showSnack(context, 'Pilih lokasi destinasi terlebih dahulu (tombol "Cari lokasi")');
      return;
    }
    FocusScope.of(context).unfocus();
    final prov = context.read<DestinationProvider>();
    final uid = context.read<AuthProvider>().user?.uid ?? '';
    final old = _editing;

    final d = Destination(
      id: old?.id ?? prov.newId(),
      name: _name.text.trim(),
      category: _category,
      description: _desc.text.trim(),
      address: _address.text.trim(),
      latitude: parseDouble(_lat.text) ?? 0,
      longitude: parseDouble(_lon.text) ?? 0,
      ticketPrice: int.tryParse(_price.text.trim()) ?? 0,
      rating: old?.rating ?? 0,
      reviewCount: old?.reviewCount ?? 0,
      imageUrl: _image.text.trim(),
      createdBy: old?.createdBy ?? uid,
      createdAt: old?.createdAt ?? DateTime.now().millisecondsSinceEpoch,
    );

    setState(() => _saving = true);
    try {
      await prov.save(d);
      if (!mounted) return;
      Navigator.pop(context, d); // mengembalikan data ke halaman sebelumnya
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showSnack(context, 'Gagal menyimpan: ${friendlyError(e)}');
    }
  }

  Future<void> _pickLocation() async {
    final name = _name.text.trim();
    final place = await showModalBottomSheet<GeoPlace>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => LocationSearchSheet(initialQuery: name.isEmpty ? '' : '$name Yogyakarta'),
    );
    if (place == null || !mounted) return;
    setState(() {
      _lat.text = place.latitude.toStringAsFixed(6);
      _lon.text = place.longitude.toStringAsFixed(6);
      _placeLabel = place.name;
    });
    if (_address.text.trim().isEmpty) _address.text = place.shortAddress;
  }

  Widget _buildLocationPicker() {
    final lat = parseDouble(_lat.text);
    final lon = parseDouble(_lon.text);
    final has = lat != null && lon != null;
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(has ? Icons.check_circle : Icons.location_searching,
                    color: has ? Colors.green : theme.colorScheme.outline),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        has
                            ? (_placeLabel.isEmpty ? 'Lokasi tersimpan' : _placeLabel)
                            : 'Lokasi belum dipilih',
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        has
                            ? 'Koordinat: ${lat.toStringAsFixed(5)}, ${lon.toStringAsFixed(5)}'
                            : 'Cari nama tempat, koordinat terisi otomatis',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _pickLocation,
                icon: const Icon(Icons.search),
                label: Text(has ? 'Ganti lokasi' : 'Cari lokasi'),
              ),
            ),
            Theme(
              data: theme.copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: 8),
                title: Text('Isi koordinat manual', style: theme.textTheme.bodyMedium),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _lat,
                          onChanged: (_) => setState(() {}),
                          keyboardType:
                              const TextInputType.numberWithOptions(decimal: true, signed: true),
                          validator: (v) => _validateCoord(v, 'Latitude', -90, 90),
                          decoration: const InputDecoration(labelText: 'Latitude'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _lon,
                          onChanged: (_) => setState(() {}),
                          keyboardType:
                              const TextInputType.numberWithOptions(decimal: true, signed: true),
                          validator: (v) => _validateCoord(v, 'Longitude', -180, 180),
                          decoration: const InputDecoration(labelText: 'Longitude'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;
    if (!isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Akses ditolak')),
        body: const EmptyView(
          icon: Icons.lock_outline,
          message: 'Hanya admin yang dapat menambah atau mengubah destinasi.',
        ),
      );
    }
    final isEdit = _editing != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Ubah Destinasi' : 'Tambah Destinasi')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Form(
                key: _formKey,
                autovalidateMode: _autoValidate,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppTextField(
                      controller: _name,
                      label: 'Nama destinasi',
                      icon: Icons.place_outlined,
                      textInputAction: TextInputAction.next,
                      maxLength: 60,
                      validator: (v) => validateMinLength(v, 'Nama destinasi', 3),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _category,
                      decoration: const InputDecoration(
                        labelText: 'Kategori',
                        prefixIcon: Icon(Icons.category_outlined),
                      ),
                      items: kCategories
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) => setState(() => _category = v ?? _category),
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: _address,
                      label: 'Alamat',
                      icon: Icons.location_on_outlined,
                      textInputAction: TextInputAction.next,
                      validator: (v) => validateMinLength(v, 'Alamat', 5),
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: _desc,
                      label: 'Deskripsi',
                      icon: Icons.notes,
                      maxLines: 4,
                      keyboardType: TextInputType.multiline,
                      maxLength: 1000,
                      validator: (v) => validateMinLength(v, 'Deskripsi', 20),
                    ),
                    const SizedBox(height: 12),
                    _buildLocationPicker(),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: _price,
                      label: 'Harga tiket (Rp, 0 = gratis)',
                      icon: Icons.confirmation_number_outlined,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      validator: validateTicketPrice,
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: _image,
                      label: 'URL gambar (opsional, https)',
                      icon: Icons.image_outlined,
                      keyboardType: TextInputType.url,
                      textInputAction: TextInputAction.done,
                      validator: validateImageUrl,
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox(
                              width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.save),
                      label: Text(isEdit ? 'Simpan perubahan' : 'Simpan'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
