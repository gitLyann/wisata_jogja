import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/destination.dart';
import '../models/itinerary.dart';
import '../providers/auth_provider.dart';
import '../providers/destination_provider.dart';
import '../providers/itinerary_provider.dart';
import '../utils/dialogs.dart';
import '../utils/helpers.dart';
import '../utils/responsive.dart';
import '../utils/share_text.dart';
import '../widgets/day_weather_tile.dart';
import '../widgets/destination_picker_sheet.dart';

/// Membuat/mengubah rencana perjalanan. Argumen opsional: Itinerary.
/// Mengembalikan Itinerary yang disimpan lewat Navigator.pop.
class ItineraryEditorScreen extends StatefulWidget {
  const ItineraryEditorScreen({super.key});

  @override
  State<ItineraryEditorScreen> createState() => _ItineraryEditorScreenState();
}

class _ItineraryEditorScreenState extends State<ItineraryEditorScreen> {
  final _title = TextEditingController();
  final Map<int, List<String>> _plan = {};
  Itinerary? _editing;
  int _days = 1;
  DateTime? _start;
  bool _inited = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_inited) return;
    _inited = true;
    final arg = ModalRoute.of(context)?.settings.arguments;
    if (arg is Itinerary) {
      _editing = arg;
      _title.text = arg.title;
      _days = arg.days.clamp(1, 3).toInt();
      if (arg.startDate > 0) {
        _start = DateTime.fromMillisecondsSinceEpoch(arg.startDate);
      }
      arg.plan.forEach((day, ids) => _plan[day] = List<String>.from(ids));
    }
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickStart() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _start ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) setState(() => _start = picked);
  }

  Future<void> _addTo(int day) async {
    final current = _plan[day] ?? <String>[];
    final result = await showDestinationPicker(context, exclude: current.toSet());
    if (result == null || result.isEmpty) return;
    setState(() => _plan[day] = [...current, ...result]);
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      showSnack(context, 'Judul rencana wajib diisi');
      return;
    }
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid == null) return;
    final prov = context.read<ItineraryProvider>();
    final plan = <int, List<String>>{
      for (var d = 1; d <= _days; d++) d: List<String>.from(_plan[d] ?? <String>[]),
    };
    final it = Itinerary(
      id: _editing?.id ?? prov.newId(uid),
      title: title,
      days: _days,
      startDate: _start?.millisecondsSinceEpoch ?? 0,
      plan: plan,
      createdAt: _editing?.createdAt ?? DateTime.now().millisecondsSinceEpoch,
    );
    setState(() => _saving = true);
    try {
      await prov.save(uid, it);
      if (!mounted) return;
      Navigator.pop(context, it);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showSnack(context, 'Gagal menyimpan: ${friendlyError(e)}');
    }
  }

  /// Bagikan rencana sesuai isian saat ini (meski belum disimpan).
  Future<void> _share() async {
    final dest = context.read<DestinationProvider>();
    final title = _title.text.trim();
    final it = Itinerary(
      id: _editing?.id ?? '',
      title: title.isEmpty ? 'Rencana perjalanan' : title,
      days: _days,
      startDate: _start?.millisecondsSinceEpoch ?? 0,
      plan: {for (var d = 1; d <= _days; d++) d: List<String>.from(_plan[d] ?? <String>[])},
    );
    if (it.totalItems == 0) {
      showSnack(context, 'Tambahkan destinasi dulu sebelum membagikan');
      return;
    }
    try {
      await shareText(itineraryShareText(it, dest.byId), subject: it.title);
    } catch (e) {
      if (mounted) showSnack(context, 'Gagal membagikan: ${friendlyError(e)}');
    }
  }

  Widget _buildDay(int day) {
    final dest = context.watch<DestinationProvider>();
    final theme = Theme.of(context);
    // Hanya destinasi yang masih ada
    final ids = (_plan[day] ?? <String>[]).where((id) => dest.byId(id) != null).toList();
    final items = ids.map((id) => dest.byId(id)!).toList();
    final totalPrice = items.fold<int>(0, (sum, Destination d) => sum + d.ticketPrice);

    String dayTitle = 'Hari $day';
    final start = _start;
    DateTime? date;
    if (start != null) {
      date = DateTime(start.year, start.month, start.day + day - 1);
      dayTitle = 'Hari $day - ${formatDateLong(date.millisecondsSinceEpoch)}';
    }

    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(dayTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 2),
            Text(
              items.isEmpty
                  ? 'Belum ada destinasi'
                  : 'Perkiraan tiket: ${formatRupiah(totalPrice)} (per orang)',
              style: theme.textTheme.bodySmall,
            ),
            // Prakiraan cuaca hari itu di lokasi destinasi pertama (REST API).
            if (items.isNotEmpty && date != null)
              DayWeatherTile(
                key: ValueKey('wx-$day-${items.first.id}-${date.millisecondsSinceEpoch}'),
                latitude: items.first.latitude,
                longitude: items.first.longitude,
                date: date,
                placeName: items.first.name,
              )
            else if (items.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Pilih tanggal mulai untuk melihat prakiraan cuaca.',
                  style: theme.textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic),
                ),
              ),
            if (items.isNotEmpty)
              ReorderableListView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                onReorder: (oldIndex, newIndex) {
                  setState(() {
                    if (newIndex > oldIndex) newIndex -= 1;
                    final moved = ids.removeAt(oldIndex);
                    ids.insert(newIndex, moved);
                    _plan[day] = ids;
                  });
                },
                children: [
                  for (var i = 0; i < items.length; i++)
                    ListTile(
                      key: ValueKey('$day-${items[i].id}'),
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(radius: 14, child: Text('${i + 1}')),
                      title: Text(items[i].name, maxLines: 2, overflow: TextOverflow.ellipsis),
                      subtitle:
                          Text('${items[i].category} - ${formatRupiah(items[i].ticketPrice)}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Hapus dari rencana',
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              setState(() {
                                ids.removeAt(i);
                                _plan[day] = ids;
                              });
                            },
                          ),
                          ReorderableDragStartListener(
                            index: i,
                            child: const Padding(
                              padding: EdgeInsets.all(8),
                              child: Icon(Icons.drag_handle),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: () => _addTo(day),
              icon: const Icon(Icons.add_location_alt_outlined),
              label: const Text('Tambah destinasi'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing == null ? 'Rencana Baru' : 'Ubah Rencana'),
        actions: [
          IconButton(
            tooltip: 'Bagikan rencana',
            icon: const Icon(Icons.share_outlined),
            onPressed: _share,
          ),
          IconButton(
            tooltip: 'Simpan',
            icon: _saving
                ? const SizedBox(
                    width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.save),
            onPressed: _saving ? null : _save,
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            // Lebih lebar di tablet agar kartu tiap hari bisa berdampingan.
            constraints: BoxConstraints(maxWidth: context.isExpanded ? 1200 : 700),
            child: ListView(
              padding: EdgeInsets.all(context.pagePadding + 4),
              children: [
                ResponsiveCenter(maxWidth: 700, child: _buildHeaderFields()),
                _buildDays(),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Kartu Hari 1..n: bertumpuk di HP, berdampingan bila layar cukup lebar
  /// (min. 320 dp per kolom).
  Widget _buildDays() {
    return LayoutBuilder(
      builder: (context, box) {
        final columns = (box.maxWidth / 320).floor().clamp(1, _days);
        if (columns == 1) {
          return Column(children: [for (var day = 1; day <= _days; day++) _buildDay(day)]);
        }
        final rows = <Widget>[];
        for (var start = 1; start <= _days; start += columns) {
          rows.add(Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var c = 0; c < columns; c++) ...[
                if (c > 0) const SizedBox(width: 12),
                Expanded(
                  child: start + c <= _days ? _buildDay(start + c) : const SizedBox.shrink(),
                ),
              ],
            ],
          ));
        }
        return Column(children: rows);
      },
    );
  }

  Widget _buildHeaderFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _title,
          decoration: const InputDecoration(
            labelText: 'Judul rencana',
            hintText: 'Mis. Liburan 2 hari di Jogja',
            prefixIcon: Icon(Icons.edit_road),
          ),
        ),
        const SizedBox(height: 16),
        Text('Lama perjalanan', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<int>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 1, label: Text('1 hari')),
              ButtonSegment(value: 2, label: Text('2 hari')),
              ButtonSegment(value: 3, label: Text('3 hari')),
            ],
            selected: {_days},
            onSelectionChanged: (s) => setState(() => _days = s.first),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _pickStart,
                icon: const Icon(Icons.event),
                label: Text(
                  _start == null
                      ? 'Pilih tanggal mulai (opsional)'
                      : 'Mulai: ${formatDateLong(_start!.millisecondsSinceEpoch)}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            if (_start != null)
              IconButton(
                tooltip: 'Hapus tanggal',
                icon: const Icon(Icons.close),
                onPressed: () => setState(() => _start = null),
              ),
          ],
        ),
      ],
    );
  }
}
