import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:bingelist/core/utils/series_sort.dart';
import 'package:bingelist/features/favourites/presentation/screens/favourites_screen.dart';
import 'package:bingelist/features/main/presentation/screens/providers/watchlist_provider.dart';
import 'package:bingelist/features/watchlist/presentation/screens/data/models/watchlist_item.dart';
import 'package:bingelist/features/watchlist/presentation/screens/watchlist_screen.dart';

void main() {
  test(
    'sorts by each option without changing the source items or statuses',
    () {
      final charlie = _item(
        id: 1,
        title: 'Charlie',
        rating: 9.5,
        addedAt: DateTime.utc(2024, 1, 1),
        status: WatchStatus.completed,
      );
      final alpha = _item(
        id: 2,
        title: 'Alpha',
        rating: 7.5,
        addedAt: DateTime.utc(2024, 1, 3),
        status: WatchStatus.watching,
      );
      final bravo = _item(
        id: 3,
        title: 'Bravo',
        rating: 8,
        addedAt: DateTime.utc(2024, 1, 2),
        status: WatchStatus.onHold,
      );
      final delta = _item(id: 4, title: 'Delta', rating: null);
      final source = [charlie, alpha, bravo, delta];

      List<int> sortedIds(SeriesSortOption option) {
        return sortSeriesItems(
          source,
          option: option,
          addedAt: (item) => item.watchlistAddedAt,
        ).map((item) => item.seriesId).toList();
      }

      expect(sortedIds(SeriesSortOption.recentlyAdded), [2, 3, 1, 4]);
      expect(sortedIds(SeriesSortOption.aToZ), [2, 3, 1, 4]);
      expect(sortedIds(SeriesSortOption.zToA), [4, 1, 3, 2]);
      expect(sortedIds(SeriesSortOption.highestRating), [1, 3, 2, 4]);
      expect(sortedIds(SeriesSortOption.lowestRating), [2, 3, 1, 4]);
      expect(source.map((item) => item.seriesId), [1, 2, 3, 4]);
      expect(charlie.status, WatchStatus.completed);
      expect(alpha.status, WatchStatus.watching);
      expect(bravo.status, WatchStatus.onHold);
    },
  );

  testWidgets('watchlist sorting can be changed from the dropdown', (
    tester,
  ) async {
    final provider = WatchlistProvider();
    provider.addToWatchlist(_item(id: 1, title: 'Example', rating: 8));

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: WatchlistScreen()),
      ),
    );

    await _selectAlphabeticalSort(tester);

    expect(find.text('A–Z'), findsOneWidget);
    expect(provider.items.single.status, WatchStatus.planToWatch);
  });

  testWidgets('favourites sorting can be changed from the dropdown', (
    tester,
  ) async {
    final provider = WatchlistProvider();
    provider.addToFavourites(_item(id: 1, title: 'Example', rating: 8));

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: FavouritesScreen()),
      ),
    );

    await _selectAlphabeticalSort(tester);

    expect(find.text('A–Z'), findsOneWidget);
    expect(provider.favouriteItems.single.status, WatchStatus.planToWatch);
  });
}

Future<void> _selectAlphabeticalSort(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('series-sort-dropdown')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('A–Z').last);
  await tester.pumpAndSettle();
  expect(
    tester
        .widget<DropdownButton<SeriesSortOption>>(
          find.byKey(const ValueKey('series-sort-dropdown')),
        )
        .value,
    SeriesSortOption.aToZ,
  );
}

WatchlistItem _item({
  required int id,
  required String title,
  required double? rating,
  DateTime? addedAt,
  WatchStatus status = WatchStatus.planToWatch,
}) {
  return WatchlistItem(
    seriesId: id,
    title: title,
    posterPath: null,
    year: '2024',
    rating: rating,
    status: status,
    watchlistAddedAt: addedAt,
    favouriteAddedAt: addedAt,
  );
}
