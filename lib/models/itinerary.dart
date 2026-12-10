/// Rencana perjalanan 1-3 hari, tersimpan di users/{uid}/itineraries.
/// `plan` memetakan nomor hari -> daftar id destinasi (berurutan).
class Itinerary {
  final String id;
  final String title;
  final int days;
  final int startDate; // millis; 0 = belum ditentukan
  final Map<int, List<String>> plan;
  final int createdAt;

  const Itinerary({
    required this.id,
    required this.title,
    this.days = 1,
    this.startDate = 0,
    this.plan = const {},
    this.createdAt = 0,
  });

  factory Itinerary.fromJson(Map<String, dynamic> json, {required String id}) {
    final plan = <int, List<String>>{};
    final raw = json['plan'];
    if (raw is Map) {
      raw.forEach((k, v) {
        final day = int.tryParse(k.toString());
        if (day != null && v is List) {
          plan[day] = v.map((e) => e.toString()).toList();
        }
      });
    }
    return Itinerary(
      id: id,
      title: json['title']?.toString() ?? '',
      days: (json['days'] as num?)?.toInt() ?? 1,
      startDate: (json['startDate'] as num?)?.toInt() ?? 0,
      plan: plan,
      createdAt: (json['createdAt'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'title': title,
        'days': days,
        'startDate': startDate,
        'plan': plan.map((day, ids) => MapEntry(day.toString(), ids)),
        'createdAt': createdAt,
      };

  List<String> itemsOfDay(int day) => plan[day] ?? const <String>[];

  int get totalItems {
    var total = 0;
    plan.forEach((day, ids) {
      if (day >= 1 && day <= days) total += ids.length;
    });
    return total;
  }
}
