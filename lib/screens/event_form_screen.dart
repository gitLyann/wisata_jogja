import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/event_item.dart';
import '../providers/auth_provider.dart';
import '../providers/event_provider.dart';
import '../utils/dialogs.dart';
import '../utils/helpers.dart';
import '../widgets/app_text_field.dart';
import '../widgets/state_views.dart';

/// Tambah/ubah event (hanya admin). Argumen opsional: EventItem.
class EventFormScreen extends StatefulWidget {
  const EventFormScreen({super.key});

  @override
  State<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends State<EventFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _location = TextEditingController();
  final _desc = TextEditingController();
  EventItem? _editing;
  DateTime? _start;
  DateTime? _end;
  bool _inited = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_inited) return;
    _inited = true;
    final arg = ModalRoute.of(context)?.settings.arguments;
    if (arg is EventItem) {
      _editing = arg;
      _title.text = arg.title;
      _location.text = arg.location;
      _desc.text = arg.description;
      _start = DateTime.fromMillisecondsSinceEpoch(arg.startAt);
      if (arg.endAt > 0) _end = DateTime.fromMillisecondsSinceEpoch(arg.endAt);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<DateTime?> _pick(DateTime? initial) {
    final now = DateTime.now();
    return showDatePicker(
      context: context,
      initialDate: initial ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final start = _start;
    if (start == null) {
      showSnack(context, 'Pilih tanggal mulai event');
      return;
    }
    final end = _end;
    if (end != null && end.isBefore(start)) {
      showSnack(context, 'Tanggal selesai tidak boleh sebelum tanggal mulai');
      return;
    }
    final prov = context.read<EventProvider>();
    final uid = context.read<AuthProvider>().user?.uid ?? '';
    final old = _editing;
    final e = EventItem(
      id: old?.id ?? prov.newId(),
      title: _title.text.trim(),
      location: _location.text.trim(),
      description: _desc.text.trim(),
      startAt: start.millisecondsSinceEpoch,
      endAt: end?.millisecondsSinceEpoch ?? 0,
      createdBy: old?.createdBy ?? uid,
      createdAt: old?.createdAt ?? DateTime.now().millisecondsSinceEpoch,
    );
    setState(() => _saving = true);
    try {
      await prov.save(e);
      if (!mounted) return;
      Navigator.pop(context, e);
    } catch (err) {
      if (!mounted) return;
      setState(() => _saving = false);
      showSnack(context, 'Gagal menyimpan: ${friendlyError(err)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;
    if (!isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Akses ditolak')),
        body: const EmptyView(
          icon: Icons.lock_outline,
          message: 'Hanya admin yang dapat menambah atau mengubah event.',
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(_editing == null ? 'Tambah Event' : 'Ubah Event')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppTextField(
                      controller: _title,
                      label: 'Judul event',
                      icon: Icons.title,
                      textInputAction: TextInputAction.next,
                      maxLength: 80,
                      validator: (v) => validateMinLength(v, 'Judul', 3),
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: _location,
                      label: 'Lokasi',
                      icon: Icons.place_outlined,
                      textInputAction: TextInputAction.next,
                      validator: (v) => validateRequired(v, 'Lokasi'),
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: _desc,
                      label: 'Deskripsi',
                      icon: Icons.notes,
                      maxLines: 4,
                      maxLength: 1000,
                      keyboardType: TextInputType.multiline,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final d = await _pick(_start);
                        if (d != null) setState(() => _start = d);
                      },
                      icon: const Icon(Icons.event),
                      label: Text(_start == null
                          ? 'Pilih tanggal mulai'
                          : 'Mulai: ${formatDateLong(_start!.millisecondsSinceEpoch)}'),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final d = await _pick(_end ?? _start);
                              if (d != null) setState(() => _end = d);
                            },
                            icon: const Icon(Icons.event_available),
                            label: Text(
                              _end == null
                                  ? 'Tanggal selesai (opsional)'
                                  : 'Selesai: ${formatDateLong(_end!.millisecondsSinceEpoch)}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        if (_end != null)
                          IconButton(
                            tooltip: 'Hapus tanggal selesai',
                            icon: const Icon(Icons.close),
                            onPressed: () => setState(() => _end = null),
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox(
                              width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.save),
                      label: Text(_editing == null ? 'Simpan' : 'Simpan perubahan'),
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
