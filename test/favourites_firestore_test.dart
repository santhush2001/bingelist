import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:bingelist/features/favourites/data/repositories/favourites_repository.dart';
import 'package:bingelist/features/main/presentation/screens/providers/watchlist_provider.dart';
import 'package:bingelist/features/watchlist/presentation/screens/data/models/watchlist_item.dart';

void main() {
  test('loads favourites live and persists additions and removals', () async {
    final repository = _MemoryFavouritesDataSource();
    final provider = WatchlistProvider(favouritesRepository: repository);
    addTearDown(() async {
      provider.dispose();
      await repository.close();
    });

    await provider.setAuthenticatedUser('user-1');
    final savedItem = _favourite(1);
    repository.emit([savedItem]);
    await Future<void>.delayed(Duration.zero);

    expect(provider.favouriteItems, [savedItem]);

    final addedItem = _favourite(2);
    provider.addToFavourites(addedItem);
    expect(repository.savedItems, [addedItem]);

    provider.removeFromFavourites(1);
    expect(repository.deletedIds, [1]);
  });
}

class _MemoryFavouritesDataSource implements FavouritesDataSource {
  final _items = <int, WatchlistItem>{};
  final _controller = StreamController<List<WatchlistItem>>.broadcast();
  final savedItems = <WatchlistItem>[];
  final deletedIds = <int>[];

  @override
  Future<void> saveFavouriteItem(WatchlistItem item) async {
    savedItems.add(item);
    _items[item.seriesId] = item;
    emit(_items.values.toList());
  }

  @override
  Stream<List<WatchlistItem>> watchFavouriteItems() => _controller.stream;

  @override
  Future<void> deleteFavouriteItem(int seriesId) async {
    deletedIds.add(seriesId);
    _items.remove(seriesId);
    emit(_items.values.toList());
  }

  void emit(List<WatchlistItem> items) => _controller.add(items);

  Future<void> close() => _controller.close();
}

WatchlistItem _favourite(int seriesId) {
  return WatchlistItem(
    seriesId: seriesId,
    title: 'Series $seriesId',
    posterPath: null,
    year: '2024',
    rating: 8.0,
  );
}
