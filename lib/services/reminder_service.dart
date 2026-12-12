import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../utils/reminder_planner.dart';

/// Notifikasi lokal terjadwal (flutter_local_notifications), khusus Android.
/// Tidak butuh internet/server: jadwal disimpan oleh sistem Android dan tetap
/// muncul walau aplikasi ditutup (dijadwalkan ulang otomatis setelah reboot).
class ReminderService {
  ReminderService._();
  static final ReminderService instance = ReminderService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static NotificationDetails _details(String body) => NotificationDetails(
        android: AndroidNotificationDetails(
          'trip_reminder',
          'Pengingat perjalanan',
          channelDescription: 'Pengingat rencana kunjungan & rencana perjalanan',
          importance: Importance.high,
          priority: Priority.high,
          styleInformation: BigTextStyleInformation(body),
        ),
      );

  Future<void> init() async {
    if (_ready || !supported) return;
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _ready = true;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  /// Meminta izin notifikasi (Android 13+). true = diizinkan.
  Future<bool> requestPermission() async {
    if (!supported) return false;
    await init();
    final granted = await _android?.requestNotificationsPermission();
    return granted ?? await _android?.areNotificationsEnabled() ?? false;
  }

  /// Membatalkan semua jadwal di [group], lalu menjadwalkan [reminders].
  /// Dipanggil setiap data wishlist / rencana berubah.
  Future<void> syncGroup(String group, List<PlannedReminder> reminders) async {
    if (!supported) return;
    await init();
    final pending = await _plugin.pendingNotificationRequests();
    for (final p in pending) {
      if ((p.payload ?? '').startsWith('$group:')) await _plugin.cancel(id: p.id);
    }
    final now = DateTime.now();
    for (final r in reminders) {
      if (!r.at.isAfter(now)) continue;
      await _plugin.zonedSchedule(
        id: r.id,
        // Waktu absolut (UTC) dari jam lokal perangkat; tidak bergantung zona waktu.
        scheduledDate: tz.TZDateTime.from(r.at, tz.UTC),
        notificationDetails: _details(r.body),
        // Tanpa izin "alarm tepat waktu"; bisa bergeser beberapa menit.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: r.title,
        body: r.body,
        payload: r.payload,
      );
    }
  }

  /// Jumlah pengingat yang sedang terjadwal.
  Future<int> pendingCount() async {
    if (!supported) return 0;
    await init();
    return (await _plugin.pendingNotificationRequests()).length;
  }

  Future<void> cancelAll() async {
    if (!supported) return;
    await init();
    await _plugin.cancelAll();
  }

  /// Notifikasi langsung, untuk mencoba apakah notifikasi aktif (demo).
  Future<void> showTest() async {
    if (!supported) return;
    await init();
    const body = 'Notifikasi aktif. Pengingat akan muncul H-1 pukul 19.00 '
        'dan pada hari-H pukul 07.00.';
    await _plugin.show(
      id: 1,
      title: 'Pengingat WisataJogja',
      body: body,
      notificationDetails: _details(body),
    );
  }
}
