
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:bingelist/core/repositories/firestore_service.dart';
import 'package:bingelist/features/watchlist/presentation/screens/data/models/watchlist_item.dart';

class WatchlistRepository {
  final FirestoreService _firestoreService;

  WatchlistRepository({FirestoreService? firestoreService})
      : _firestoreService = firestoreService ?? FirestoreService();

  CollectionReference<Map<String, dynamic>> get _watchlistCollection {
    return _firestoreService.userCollection('watchlist');
  }

  // Save or update a series in Firestore.
  Future<void> saveWatchlistItem(WatchlistItem item) async {
    await _watchlistCollection.doc(item.seriesId.toString()).set(
      item.toFirestore(),
    );
  }

  // Load all watchlist items from Firestore.
  Future<List<WatchlistItem>> getWatchlistItems() async {
    final snapshot = await _watchlistCollection.get();

    return snapshot.docs.map((document) {
      return WatchlistItem.fromFirestore(document.data());
    }).toList();
  }

  // Listen for real-time watchlist changes.
  Stream<List<WatchlistItem>> watchWatchlistItems() {
    return _watchlistCollection.snapshots().map((snapshot) {
      return snapshot.docs.map((document) {
        return WatchlistItem.fromFirestore(document.data());
      }).toList();
    });
  }

  // Delete a series from Firestore.
  Future<void> deleteWatchlistItem(int seriesId) async {
    await _watchlistCollection.doc(seriesId.toString()).delete();
  }
}
