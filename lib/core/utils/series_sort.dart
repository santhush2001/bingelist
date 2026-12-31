import 'package:bingelist/features/watchlist/presentation/screens/data/models/watchlist_item.dart';

enum SeriesSortOption {
  recentlyAdded('Recently Added'),
  aToZ('A–Z'),
  zToA('Z–A'),
  highestRating('Highest Rating'),
  lowestRating('Lowest Rating');

  const SeriesSortOption(this.label);

  final String label;
}

List<WatchlistItem> sortSeriesItems(
  Iterable<WatchlistItem> items, {
  required SeriesSortOption option,
  required DateTime? Function(WatchlistItem item) addedAt,
}) {
  final sortedItems = List<WatchlistItem>.of(items);

  int compareAddedAt(WatchlistItem first, WatchlistItem second) {
    final firstAddedAt = addedAt(first);
    final secondAddedAt = addedAt(second);
    if (firstAddedAt == null) return secondAddedAt == null ? 0 : 1;
    if (secondAddedAt == null) return -1;
    return secondAddedAt.compareTo(firstAddedAt);
  }

  int compareRating(
    double? firstRating,
    double? secondRating, {
    required bool descending,
  }) {
    if (firstRating == null) return secondRating == null ? 0 : 1;
    if (secondRating == null) return -1;
    return descending
        ? secondRating.compareTo(firstRating)
        : firstRating.compareTo(secondRating);
  }

  sortedItems.sort((first, second) {
    final comparison = switch (option) {
      SeriesSortOption.recentlyAdded => compareAddedAt(first, second),
      SeriesSortOption.aToZ => first.title.toLowerCase().compareTo(
        second.title.toLowerCase(),
      ),
      SeriesSortOption.zToA => second.title.toLowerCase().compareTo(
        first.title.toLowerCase(),
      ),
      SeriesSortOption.highestRating => compareRating(
        first.rating,
        second.rating,
        descending: true,
      ),
      SeriesSortOption.lowestRating => compareRating(
        first.rating,
        second.rating,
        descending: false,
      ),
    };

    if (comparison != 0) return comparison;
    return first.seriesId.compareTo(second.seriesId);
  });

  return sortedItems;
}
