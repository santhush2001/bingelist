import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:bingelist/core/repositories/firestore_service.dart';
import 'package:bingelist/features/watchlist/presentation/screens/data/models/watchlist_item.dart';

abstract interface class FavouritesDataSource {
  Future<void> saveFavouriteItem(WatchlistItem item);
  Stream<List<WatchlistItem>> watchFavouriteItems();
  Future<void> deleteFavouriteItem(int seriesId);
}

class FavouritesRepository implements FavouritesDataSource {
  FavouritesRepository({FirestoreService? firestoreService})
    : _firestoreService = firestoreService ?? FirestoreService();

  final FirestoreService _firestoreService;

  CollectionReference<Map<String, dynamic>> get _favouritesCollection {
    return _firestoreService.userCollection('favourites');
  }

  @override
  Future<void> saveFavouriteItem(WatchlistItem item) async {
    await _favouritesCollection.doc(item.seriesId.toString()).set({
      'seriesId': item.seriesId,
      'title': item.title,
      'posterPath': item.posterPath,
      'year': item.year,
      'rating': item.rating,
      'addedAt': item.favouriteAddedAt,
    });
  }

  @override
  Stream<List<WatchlistItem>> watchFavouriteItems() {
    return _favouritesCollection.snapshots().map((snapshot) {
      return snapshot.docs.map((document) {
        return WatchlistItem.fromFirestore(document.data(), isFavourite: true);
      }).toList();
    });
  }

  @override
  Future<void> deleteFavouriteItem(int seriesId) async {
    await _favouritesCollection.doc(seriesId.toString()).delete();
  }
}
