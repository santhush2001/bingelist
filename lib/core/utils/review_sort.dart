import 'package:bingelist/features/reviews/data/models/series_review.dart';

enum ReviewSortOption {
  highestRating('Highest Rating'),
  lowestRating('Lowest Rating'),
  aToZ('A–Z'),
  zToA('Z–A'),
  recentlyRated('Recently Rated'),
  oldestRated('Oldest Rated');

  const ReviewSortOption(this.label);

  final String label;
}

List<SeriesReview> sortSeriesReviews(
  Iterable<SeriesReview> reviews, {
  required ReviewSortOption option,
}) {
  final sortedReviews = List<SeriesReview>.of(reviews);

  int compareRatedAt(SeriesReview first, SeriesReview second) {
    final firstRatedAt = first.updatedAt ?? first.createdAt;
    final secondRatedAt = second.updatedAt ?? second.createdAt;
    if (firstRatedAt == null) return secondRatedAt == null ? 0 : 1;
    if (secondRatedAt == null) return -1;
    return option == ReviewSortOption.recentlyRated
        ? secondRatedAt.compareTo(firstRatedAt)
        : firstRatedAt.compareTo(secondRatedAt);
  }

  sortedReviews.sort((first, second) {
    final comparison = switch (option) {
      ReviewSortOption.highestRating => second.personalRating.compareTo(
        first.personalRating,
      ),
      ReviewSortOption.lowestRating => first.personalRating.compareTo(
        second.personalRating,
      ),
      ReviewSortOption.aToZ => first.title.toLowerCase().compareTo(
        second.title.toLowerCase(),
      ),
      ReviewSortOption.zToA => second.title.toLowerCase().compareTo(
        first.title.toLowerCase(),
      ),
      ReviewSortOption.recentlyRated ||
      ReviewSortOption.oldestRated => compareRatedAt(first, second),
    };

    if (comparison != 0) return comparison;
    return first.seriesId.compareTo(second.seriesId);
  });

  return sortedReviews;
}
