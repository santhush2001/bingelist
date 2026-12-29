
enum WatchStatus {
  watching,
  completed,
  planToWatch,
  onHold,
  dropped,
}

class WatchlistItem {
  final int seriesId;
  final String title;
  final String? posterPath;
  final String year;
  final double? rating;
  WatchStatus status;

  WatchlistItem({
    required this.seriesId,
    required this.title,
    required this.posterPath,
    required this.year,
    required this.rating,
    this.status = WatchStatus.planToWatch,
  });
}
