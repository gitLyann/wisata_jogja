/// Event / agenda budaya Yogyakarta (koleksi `events`, dikelola admin).
class EventItem {
  final String id;
  final String title;
  final String description;
  final String location;
  final int startAt; // millis
  final int endAt; // millis; 0 = satu hari
  final String createdBy;
  final int createdAt;

  const EventItem({
    required this.id,
    required this.title,
    this.description = '',
    this.location = '',
    required this.startAt,
    this.endAt = 0,
    this.createdBy = '',
    this.createdAt = 0,
  });

  factory EventItem.fromJson(Map<String, dynamic> json, {required String id}) {
    return EventItem(
      id: id,
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      location: json['location']?.toString() ?? '',
      startAt: (json['startAt'] as num?)?.toInt() ?? 0,
      endAt: (json['endAt'] as num?)?.toInt() ?? 0,
      createdBy: json['createdBy']?.toString() ?? '',
      createdAt: (json['createdAt'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'title': title,
        'description': description,
        'location': location,
        'startAt': startAt,
        'endAt': endAt,
        'createdBy': createdBy,
        'createdAt': createdAt,
      };

  /// Hari terakhir event (untuk menentukan "akan datang" atau "sudah lewat").
  int get lastDay => endAt > 0 ? endAt : startAt;
}
