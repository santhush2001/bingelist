import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:bingelist/core/services/series_release_info.dart';
import 'package:bingelist/core/services/tmdb_service.dart';
import 'package:bingelist/core/utils/series_genres.dart';
import 'package:bingelist/core/utils/series_runtime.dart';
import 'package:bingelist/features/favourites/data/repositories/favourites_repository.dart';

import 'package:bingelist/features/watchlist/presentation/screens/data/models/watchlist_item.dart';
import 'package:bingelist/features/watchlist/presentation/screens/data/models/repositories/watchlist_repository.dart';

class WatchlistProvider extends ChangeNotifier {
  WatchlistProvider({
    TMDBService Function()? tmdbServiceFactory,
    this.watchlistRepository,
    this.favouritesRepository,
  }) : _tmdbServiceFactory = tmdbServiceFactory ?? TMDBService.new;

  final TMDBService Function() _tmdbServiceFactory;
  final WatchlistRepository? watchlistRepository;
  final FavouritesDataSource? favouritesRepository;
  final List<WatchlistItem> _items = [];
  final Map<int, WatchlistItem> _favourites = {};
  DateTime? _lastReleaseSyncAt;
  Future<int>? _releaseSync;
  String? _activeUserId;
  StreamSubscription<List<WatchlistItem>>? _watchlistSubscription;
  StreamSubscription<List<WatchlistItem>>? _favouritesSubscription;

  List<WatchlistItem> get items => List.unmodifiable(_items);
  List<WatchlistItem> get favouriteItems =>
      List.unmodifiable(_favourites.values);

  Future<void> setAuthenticatedUser(String? userId) async {
    if (userId == _activeUserId) return;

    _activeUserId = userId;
    final previousSubscription = _watchlistSubscription;
    final previousFavouritesSubscription = _favouritesSubscription;
    _watchlistSubscription = null;
    _favouritesSubscription = null;
    _items.clear();
    _favourites.clear();
    _lastReleaseSyncAt = null;
    _releaseSync = null;

    await previousSubscription?.cancel();
    await previousFavouritesSubscription?.cancel();
    notifyListeners();
    if (userId == null || userId != _activeUserId) return;

    final watchlistRepository = this.watchlistRepository;
    if (watchlistRepository != null) {
      _watchlistSubscription = watchlistRepository.watchWatchlistItems().listen(
        (items) {
          if (userId != _activeUserId) return;
          _items
            ..clear()
            ..addAll(items);
          notifyListeners();
        },
        onError: (Object error, StackTrace stackTrace) {
          if (userId != _activeUserId) return;
          debugPrint('Could not load watchlist from Firestore: $error');
        },
      );
    }

    final favouritesRepository = this.favouritesRepository;
    if (favouritesRepository != null) {
      _favouritesSubscription = favouritesRepository
          .watchFavouriteItems()
          .listen(
            (items) {
              if (userId != _activeUserId) return;
              _favourites
                ..clear()
                ..addEntries(
                  items.map((item) => MapEntry(item.seriesId, item)),
                );
              notifyListeners();
            },
            onError: (Object error, StackTrace stackTrace) {
              if (userId != _activeUserId) return;
              debugPrint('Could not load favourites from Firestore: $error');
            },
          );
    }
  }

  @override
  void dispose() {
    unawaited(_watchlistSubscription?.cancel());
    unawaited(_favouritesSubscription?.cancel());
    super.dispose();
  }

  void _saveWatchlistItem(WatchlistItem item) {
    final repository = watchlistRepository;
    if (repository == null) return;

    unawaited(
      repository.saveWatchlistItem(item).catchError((
        Object error,
        StackTrace stackTrace,
      ) {
        debugPrint('Could not save watchlist item to Firestore: $error');
      }),
    );
  }

  void _deleteWatchlistItem(int seriesId) {
    final repository = watchlistRepository;
    if (repository == null) return;

    unawaited(
      repository.deleteWatchlistItem(seriesId).catchError((
        Object error,
        StackTrace stackTrace,
      ) {
        debugPrint('Could not delete watchlist item from Firestore: $error');
      }),
    );
  }

  void _saveFavouriteItem(WatchlistItem item) {
    final repository = favouritesRepository;
    if (repository == null) return;

    unawaited(
      repository.saveFavouriteItem(item).catchError((
        Object error,
        StackTrace stackTrace,
      ) {
        debugPrint('Could not save favourite to Firestore: $error');
      }),
    );
  }

  void _deleteFavouriteItem(int seriesId) {
    final repository = favouritesRepository;
    if (repository == null) return;

    unawaited(
      repository.deleteFavouriteItem(seriesId).catchError((
        Object error,
        StackTrace stackTrace,
      ) {
        debugPrint('Could not delete favourite from Firestore: $error');
      }),
    );
  }

  bool isFavourite(int seriesId) => _favourites.containsKey(seriesId);

  void addToFavourites(WatchlistItem item) {
    if (_favourites.containsKey(item.seriesId)) return;

    item.favouriteAddedAt ??= DateTime.now();
    _favourites[item.seriesId] = item;
    notifyListeners();
    _saveFavouriteItem(item);
  }

  void removeFromFavourites(int seriesId) {
    if (_favourites.remove(seriesId) != null) {
      notifyListeners();
      _deleteFavouriteItem(seriesId);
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

    item.watchlistAddedAt ??= DateTime.now();
    _items.add(item);
    notifyListeners();
    _saveWatchlistItem(item);
  }

  // Remove a series from the watchlist.
  void removeFromWatchlist(int seriesId) {
    _items.removeWhere((item) => item.seriesId == seriesId);

    notifyListeners();
    _deleteWatchlistItem(seriesId);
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
    _saveWatchlistItem(item);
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
    _saveWatchlistItem(item);
  }

  void updateSeriesProgress(
    int seriesId, {
    required int? releasedEpisodeCount,
    required bool isEnded,
    bool hasUpcomingEpisodes = false,
    Map<int, Set<int>>? releasedEpisodesBySeason,
    List<String>? genres,
    int? episodeRuntimeMinutes,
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
    if (genres != null) {
      item.genres = List.of(genres);
    }
    if (episodeRuntimeMinutes != null && episodeRuntimeMinutes > 0) {
      item.episodeRuntimeMinutes = episodeRuntimeMinutes;
    }
    if ((hasNewEpisodes || hasUpcomingEpisodes) &&
        item.status == WatchStatus.completed) {
      item.status = WatchStatus.watching;
    }
    _syncStatusWithProgress(item);
    notifyListeners();
    _saveWatchlistItem(item);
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
            genres: readSeriesGenres(details['genres']),
            episodeRuntimeMinutes: readAverageEpisodeRuntimeMinutes(
              details['episode_run_time'],
            ),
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
    _saveWatchlistItem(item);
  }
}
