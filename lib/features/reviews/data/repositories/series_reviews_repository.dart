import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:bingelist/core/repositories/firestore_service.dart';
import 'package:bingelist/features/reviews/data/models/series_review.dart';

abstract interface class SeriesReviewsDataSource {
  Stream<List<SeriesReview>> watchReviews();
  Stream<SeriesReview?> watchReview(int seriesId);
  Future<void> saveReview(SeriesReview review);
  Future<void> deleteReview(int seriesId);
}

class SeriesReviewsRepository implements SeriesReviewsDataSource {
  SeriesReviewsRepository({FirestoreService? firestoreService})
    : _firestoreService = firestoreService ?? FirestoreService();

  final FirestoreService _firestoreService;

  CollectionReference<Map<String, dynamic>> get _reviewsCollection {
    return _firestoreService.userCollection('reviews');
  }

  @override
  Stream<List<SeriesReview>> watchReviews() {
    return _reviewsCollection.snapshots().map((snapshot) {
      return snapshot.docs
          .map((document) => SeriesReview.fromFirestore(document.data()))
          .toList();
    });
  }

  @override
  Stream<SeriesReview?> watchReview(int seriesId) {
    return _reviewsCollection.doc(seriesId.toString()).snapshots().map((
      snapshot,
    ) {
      final data = snapshot.data();
      return data == null ? null : SeriesReview.fromFirestore(data);
    });
  }

  @override
  Future<void> saveReview(SeriesReview review) async {
    final document = _reviewsCollection.doc(review.seriesId.toString());
    final existing = await document.get();
    final existingCreatedAt = existing.data()?['createdAt'];

    await document.set({
      ...review.toFirestore(),
      'createdAt': existingCreatedAt ?? FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deleteReview(int seriesId) async {
    await _reviewsCollection.doc(seriesId.toString()).delete();
  }
}
