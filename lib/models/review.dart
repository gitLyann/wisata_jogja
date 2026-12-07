/// Ulasan pengguna untuk sebuah destinasi.
class Review {
  final String id;
  final String userId;
  final String userName;
  final int rating; // 1..5
  final String comment;
  final int createdAt;

  const Review({
    this.id = '',
    required this.userId,
    required this.userName,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  factory Review.fromJson(Map<String, dynamic> json, {String id = ''}) {
    return Review(
      id: id,
      userId: json['userId']?.toString() ?? '',
      userName: json['userName']?.toString() ?? 'Anonim',
      rating: (json['rating'] as num?)?.toInt() ?? 0,
      comment: json['comment']?.toString() ?? '',
      createdAt: (json['createdAt'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'userId': userId,
        'userName': userName,
        'rating': rating,
        'comment': comment,
        'createdAt': createdAt,
      };
}
