import 'package:material_ui/material_ui.dart';
import 'package:bingelist/core/services/series_release_info.dart';
import 'package:bingelist/core/services/tmdb_service.dart';

import 'package:bingelist/features/watchlist/presentation/screens/data/models/watchlist_item.dart';

class WatchlistProvider extends ChangeNotifier {
  WatchlistProvider({TMDBService Function()? tmdbServiceFactory})
    : _tmdbServiceFactory = tmdbServiceFactory ?? TMDBService.new;

  final TMDBService Function() _tmdbServiceFactory;
  final List<WatchlistItem> _items = [];
  final Map<int, WatchlistItem> _favourites = {};
  DateTime? _lastReleaseSyncAt;
  Future<int>? _releaseSync;

  List<WatchlistItem> get items => List.unmodifiable(_items);
  List<WatchlistItem> get favouriteItems =>
      List.unmodifiable(_favourites.values);

  bool isFavourite(int seriesId) => _favourites.containsKey(seriesId);

  void addToFavourites(WatchlistItem item) {
    if (_favourites.containsKey(item.seriesId)) return;

    _favourites[item.seriesId] = item;
    notifyListeners();
  }

  void removeFromFavourites(int seriesId) {
    if (_favourites.remove(seriesId) != null) {
      notifyListeners();
    }
  }

  void toggleFavourite(WatchlistItem item) {
    if (isFavourite(item.seriesId)) {
      removeFromFavourites(item.seriesId);
    } else {
      addToFavourites(item);
    }
  }

  // Add a series to the watchlist.
  void addToWatchlist(WatchlistItem item) {
    final existingIndex = _items.indexWhere(
      (element) => element.seriesId == item.seriesId,
    );

    if (existingIndex != -1) {
      return;
    }

    _items.add(item);
    notifyListeners();
  }

  // Remove a series from the watchlist.
  void removeFromWatchlist(int seriesId) {
    _items.removeWhere((item) => item.seriesId == seriesId);

    notifyListeners();
  }

  // Check whether a series is already in the watchlist.
  bool isInWatchlist(int seriesId) {
    return _items.any((item) => item.seriesId == seriesId);
  }

  WatchlistItem? itemForSeries(int seriesId) {
    for (final item in _items) {
      if (item.seriesId == seriesId) {
        return item;
      }
    }

    return null;
  }

  void toggleEpisode(int seriesId, int seasonNumber, int episodeNumber) {
    final item = itemForSeries(seriesId);
    if (item == null) return;

    final previousWatchedEpisodeCount = item.watchedEpisodeCount;
    final previousStatus = item.status;
    item.toggleEpisode(seasonNumber, episodeNumber);
    _updateStatusForEpisodeProgress(
      item,
      previousStatus,
      previousWatchedEpisodeCount,
    );
    notifyListeners();
  }

  void setSeasonWatched(
    int seriesId,
    int seasonNumber,
    Iterable<int> episodeNumbers,
    bool watched,
  ) {
    final item = itemForSeries(seriesId);
    if (item == null) return;

    final previousWatchedEpisodeCount = item.watchedEpisodeCount;
    final previousStatus = item.status;
    item.setSeasonWatched(seasonNumber, episodeNumbers, watched);
    _updateStatusForEpisodeProgress(
      item,
      previousStatus,
      previousWatchedEpisodeCount,
    );
    notifyListeners();
  }

  void updateSeriesProgress(
    int seriesId, {
    required int? releasedEpisodeCount,
    required bool isEnded,
    bool hasUpcomingEpisodes = false,
    Map<int, Set<int>>? releasedEpisodesBySeason,
  }) {
    final item = itemForSeries(seriesId);
    if (item == null) return;

    final hasNewEpisodes =
        releasedEpisodesBySeason != null &&
        item.updateReleasedEpisodes(releasedEpisodesBySeason);
    if (releasedEpisodeCount != null) {
      item.totalEpisodes = releasedEpisodeCount;
    }
    item.isEnded = isEnded;
    item.hasUpcomingEpisodes = hasUpcomingEpisodes;
    if ((hasNewEpisodes || hasUpcomingEpisodes) &&
        item.status == WatchStatus.completed) {
      item.status = WatchStatus.watching;
    }
    _syncStatusWithProgress(item);
    notifyListeners();
  }

  Future<int> syncSeriesReleases({bool force = false}) {
    final activeSync = _releaseSync;
    if (activeSync != null) return activeSync;
    if (_items.isEmpty) return Future.value(0);

    final lastSync = _lastReleaseSyncAt;
    if (!force &&
        lastSync != null &&
        DateTime.now().difference(lastSync) < const Duration(hours: 24)) {
      return Future.value(0);
    }

    final sync = _performReleaseSync();
    _releaseSync = sync;
    return sync;
  }

  Future<int> _performReleaseSync() async {
    final tmdbService = _tmdbServiceFactory();
    var failedCount = 0;
    notifyListeners();

    try {
      for (final item in List<WatchlistItem>.of(_items)) {
        try {
          final details = await tmdbService.getSeriesDetails(item.seriesId);
          final releaseInfo = SeriesReleaseInfo.fromDetails(details);
          updateSeriesProgress(
            item.seriesId,
            releasedEpisodeCount: releaseInfo.releasedEpisodeCount,
            isEnded: releaseInfo.isEnded,
            hasUpcomingEpisodes: releaseInfo.hasUpcomingEpisodes,
            releasedEpisodesBySeason: releaseInfo.hasReleasedEpisodeData
                ? releaseInfo.releasedEpisodesBySeason
                : null,
          );
        } catch (error) {
          failedCount++;
          debugPrint(
            'Could not refresh release information for '
            '${item.title} (${item.seriesId}): $error',
          );
        }
      }
      _lastReleaseSyncAt = DateTime.now();
      return failedCount;
    } finally {
      tmdbService.dispose();
      _releaseSync = null;
      notifyListeners();
    }
  }

  void _updateStatusForEpisodeProgress(
    WatchlistItem item,
    WatchStatus previousStatus,
    int previousWatchedEpisodeCount,
  ) {
    if (previousStatus == WatchStatus.completed &&
        (item.hasUnwatchedEpisodes ||
            item.watchedEpisodeCount < previousWatchedEpisodeCount ||
            (item.totalEpisodes > 0 &&
                item.watchedEpisodeCount < item.totalEpisodes))) {
      item.status = WatchStatus.watching;
    } else if (item.isEnded &&
        !item.hasUpcomingEpisodes &&
        item.totalEpisodes > 0 &&
        item.watchedEpisodeCount >= item.totalEpisodes) {
      item.status = WatchStatus.completed;
    } else if (previousStatus == WatchStatus.planToWatch &&
        item.watchedEpisodeCount > 0) {
      item.status = WatchStatus.watching;
    }
  }

  void _syncStatusWithProgress(WatchlistItem item) {
    if (item.isEnded &&
        !item.hasUpcomingEpisodes &&
        item.totalEpisodes > 0 &&
        item.watchedEpisodeCount >= item.totalEpisodes) {
      item.status = WatchStatus.completed;
    } else if (item.status == WatchStatus.planToWatch &&
        item.watchedEpisodeCount > 0) {
      item.status = WatchStatus.watching;
    }
  }

  // Update a series' watch status.
  void updateStatus(int seriesId, WatchStatus newStatus) {
    final index = _items.indexWhere((item) => item.seriesId == seriesId);

    if (index == -1) return;

    final item = _items[index];
    item.status = newStatus;
    if (newStatus == WatchStatus.completed) {
      item.markAllEpisodesWatched();
      if (item.hasUpcomingEpisodes) {
        item.status = WatchStatus.watching;
      }
    }
    notifyListeners();
  }
}
