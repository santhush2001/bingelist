import 'package:cloud_firestore/cloud_firestore.dart';

class SeriesReview {
  const SeriesReview({
    required this.seriesId,
    required this.title,
    required this.year,
    required this.personalRating,
    required this.review,
    this.posterPath,
    this.createdAt,
    this.updatedAt,
  });

  final int seriesId;
  final String title;
  final String year;
  final double personalRating;
  final String review;
  final String? posterPath;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory SeriesReview.fromFirestore(Map<String, dynamic> data) {
    final seriesId = data['seriesId'];
    final personalRating = data['personalRating'];
    if (seriesId is! num || personalRating is! num) {
      throw const FormatException('Invalid series review data.');
    }

    return SeriesReview(
      seriesId: seriesId.toInt(),
      title: data['title'] as String? ?? 'Unknown Series',
      year: data['year'] as String? ?? '—',
      personalRating: personalRating.toDouble(),
      review: data['review'] as String? ?? '',
      posterPath: data['posterPath'] as String?,
      createdAt: _dateFromFirestore(data['createdAt']),
      updatedAt: _dateFromFirestore(data['updatedAt']),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'seriesId': seriesId,
      'title': title,
      'year': year,
      'posterPath': posterPath,
      'personalRating': personalRating,
      'review': review,
    };
  }

  static DateTime? _dateFromFirestore(Object? value) {
    return switch (value) {
      Timestamp timestamp => timestamp.toDate(),
      DateTime dateTime => dateTime,
      String value => DateTime.tryParse(value),
      _ => null,
    };
  }
}
