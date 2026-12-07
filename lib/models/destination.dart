/// Model data destinasi wisata (Job 3: class + constructor + fromJson/toMap).
class Destination {
  final String id;
  final String name;
  final String category;
  final String description;
  final String address;
  final double latitude;
  final double longitude;
  final int ticketPrice;
  final double rating;
  final int reviewCount;
  final String imageUrl;
  final String createdBy;
  final int createdAt;

  const Destination({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.ticketPrice = 0,
    this.rating = 0,
    this.reviewCount = 0,
    this.imageUrl = '',
    this.createdBy = '',
    this.createdAt = 0,
  });

  /// Dipakai untuk Firestore maupun SQLite (semua nilai primitif).
  factory Destination.fromJson(Map<String, dynamic> json) {
    return Destination(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      category: json['category']?.toString() ?? 'Budaya',
      description: json['description']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
      ticketPrice: (json['ticketPrice'] as num?)?.toInt() ?? 0,
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      reviewCount: (json['reviewCount'] as num?)?.toInt() ?? 0,
      imageUrl: json['imageUrl']?.toString() ?? '',
      createdBy: json['createdBy']?.toString() ?? '',
      createdAt: (json['createdAt'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'category': category,
        'description': description,
        'address': address,
        'latitude': latitude,
        'longitude': longitude,
        'ticketPrice': ticketPrice,
        'rating': rating,
        'reviewCount': reviewCount,
        'imageUrl': imageUrl,
        'createdBy': createdBy,
        'createdAt': createdAt,
      };

  Destination copyWith({
    String? name,
    String? category,
    String? description,
    String? address,
    double? latitude,
    double? longitude,
    int? ticketPrice,
    double? rating,
    int? reviewCount,
    String? imageUrl,
  }) {
    return Destination(
      id: id,
      name: name ?? this.name,
      category: category ?? this.category,
      description: description ?? this.description,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      ticketPrice: ticketPrice ?? this.ticketPrice,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      imageUrl: imageUrl ?? this.imageUrl,
      createdBy: createdBy,
      createdAt: createdAt,
    );
  }
}
