import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:bingelist/core/utils/series_runtime.dart';

enum WatchStatus { watching, completed, planToWatch, onHold }

class WatchlistItem {
  final int seriesId;
  final String title;
  final String? posterPath;
  final String year;
  final double? rating;
  List<String>? _genres;
  DateTime? watchlistAddedAt;
  DateTime? favouriteAddedAt;

  WatchStatus status;

  // Episode tracking information
  int totalEpisodes;
  int? _episodeRuntimeMinutes;
  bool isEnded;
  bool hasUpcomingEpisodes;
  final Map<int, Set<int>> watchedEpisodes;
  final Map<int, Set<int>> _unwatchedEpisodes = {};
  final Map<int, Set<int>> _knownEpisodesBySeason = {};
  bool _allEpisodesWatched = false;
  bool _hasEpisodeCatalogSnapshot = false;

  WatchlistItem({
    required this.seriesId,
    required this.title,
    required this.posterPath,
    required this.year,
    required this.rating,
    List<String> genres = const [],
    this.status = WatchStatus.planToWatch,
    this.totalEpisodes = 0,
    int episodeRuntimeMinutes = defaultEpisodeRuntimeMinutes,
    this.isEnded = false,
    this.hasUpcomingEpisodes = false,
    this.watchlistAddedAt,
    this.favouriteAddedAt,
    Map<int, Set<int>>? watchedEpisodes,
  }) : _genres = List.of(genres),
       watchedEpisodes = watchedEpisodes ?? {} {
    _episodeRuntimeMinutes = episodeRuntimeMinutes;
    if (status == WatchStatus.completed) {
      _allEpisodesWatched = true;
    }
  }

  List<String> get genres => _genres ??= <String>[];

  set genres(List<String> value) => _genres = value;

  int get episodeRuntimeMinutes =>
      _episodeRuntimeMinutes ??= defaultEpisodeRuntimeMinutes;

  set episodeRuntimeMinutes(int value) => _episodeRuntimeMinutes = value;

  // Number of watched episodes
  int get watchedEpisodeCount {
    if (_allEpisodesWatched) {
      final unwatchedCount = _unwatchedEpisodes.values.fold(
        0,
        (total, episodes) => total + episodes.length,
      );
      return (totalEpisodes - unwatchedCount).clamp(0, totalEpisodes).toInt();
    }

    return watchedEpisodes.values.fold(
      0,
      (total, episodes) => total + episodes.length,
    );
  }

  bool get hasUnwatchedEpisodes =>
      _unwatchedEpisodes.values.any((episodes) => episodes.isNotEmpty);

  void markAllEpisodesWatched() {
    _allEpisodesWatched = true;
    _unwatchedEpisodes.clear();
  }

  bool updateReleasedEpisodes(Map<int, Set<int>> episodesBySeason) {
    if (episodesBySeason.isEmpty) return false;

    var hasNewEpisodes = false;
    if (_hasEpisodeCatalogSnapshot) {
      for (final entry in episodesBySeason.entries) {
        final newEpisodes = entry.value.difference(
          _knownEpisodesBySeason[entry.key] ?? const <int>{},
        );
        if (newEpisodes.isEmpty) continue;

        hasNewEpisodes = true;
        if (_allEpisodesWatched) {
          _unwatchedEpisodes
              .putIfAbsent(entry.key, () => {})
              .addAll(newEpisodes);
        }
      }
    }

    _knownEpisodesBySeason
      ..clear()
      ..addAll({
        for (final entry in episodesBySeason.entries)
          entry.key: Set<int>.of(entry.value),
      });
    _hasEpisodeCatalogSnapshot = true;
    return hasNewEpisodes;
  }

  // Calculate watching progress
  double get progress {
    if (totalEpisodes <= 0) return 0.0;

    return (watchedEpisodeCount / totalEpisodes).clamp(0.0, 1.0);
  }

  bool get isCaughtUp =>
      (!isEnded || hasUpcomingEpisodes) &&
      totalEpisodes > 0 &&
      watchedEpisodeCount >= totalEpisodes;

  // Check whether an episode is watched
  bool isEpisodeWatched(int seasonNumber, int episodeNumber) {
    if (_allEpisodesWatched) {
      return !(_unwatchedEpisodes[seasonNumber]?.contains(episodeNumber) ??
          false);
    }

    return watchedEpisodes[seasonNumber]?.contains(episodeNumber) ?? false;
  }

  // Mark an episode as watched or unwatched
  void toggleEpisode(int seasonNumber, int episodeNumber) {
    if (_allEpisodesWatched) {
      final episodes = _unwatchedEpisodes.putIfAbsent(seasonNumber, () => {});
      if (!episodes.add(episodeNumber)) {
        episodes.remove(episodeNumber);
        if (episodes.isEmpty) {
          _unwatchedEpisodes.remove(seasonNumber);
        }
      }
      return;
    }

    final episodes = watchedEpisodes.putIfAbsent(seasonNumber, () => {});
    if (episodes.contains(episodeNumber)) {
      episodes.remove(episodeNumber);
      if (episodes.isEmpty) {
        watchedEpisodes.remove(seasonNumber);
      }
    } else {
      episodes.add(episodeNumber);
    }
  }

  void setSeasonWatched(
    int seasonNumber,
    Iterable<int> episodeNumbers,
    bool watched,
  ) {
    final episodes = episodeNumbers.toSet();

    if (_allEpisodesWatched) {
      if (watched) {
        _unwatchedEpisodes.remove(seasonNumber);
      } else if (episodes.isNotEmpty) {
        _unwatchedEpisodes[seasonNumber] = episodes;
      }
      return;
    }

    if (watched && episodes.isNotEmpty) {
      watchedEpisodes[seasonNumber] = episodes;
    } else {
      watchedEpisodes.remove(seasonNumber);
    }
  }

  // Convert the watchlist item into Firestore-compatible data.
  Map<String, dynamic> toFirestore() {
    Map<String, List<int>> encodeEpisodes(Map<int, Set<int>> episodes) {
      return {
        for (final entry in episodes.entries)
          entry.key.toString(): entry.value.toList()..sort(),
      };
    }

    return {
      'seriesId': seriesId,
      'title': title,
      'posterPath': posterPath,
      'year': year,
      'rating': rating,
      'genres': genres,
      'addedAt': watchlistAddedAt,
      'status': status.name,
      'totalEpisodes': totalEpisodes,
      'episodeRuntimeMinutes': episodeRuntimeMinutes,
      'isEnded': isEnded,
      'hasUpcomingEpisodes': hasUpcomingEpisodes,
      'watchedEpisodes': encodeEpisodes(watchedEpisodes),
      'unwatchedEpisodes': encodeEpisodes(_unwatchedEpisodes),
      'knownEpisodesBySeason': encodeEpisodes(_knownEpisodesBySeason),
      'allEpisodesWatched': _allEpisodesWatched,
      'hasEpisodeCatalogSnapshot': _hasEpisodeCatalogSnapshot,
    };
  }

  // Restore a watchlist item from Firestore data.
  factory WatchlistItem.fromFirestore(
    Map<String, dynamic> data, {
    bool isFavourite = false,
  }) {
    DateTime? decodeAddedAt(Object? value) {
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      return null;
    }

    Map<int, Set<int>> decodeEpisodes(Object? value) {
      if (value is! Map) return {};

      return {
        for (final entry in value.entries)
          int.parse(entry.key.toString()): Set<int>.from(
            (entry.value as List).map((episode) => (episode as num).toInt()),
          ),
      };
    }

    final savedStatus = WatchStatus.values.firstWhere(
      (status) => status.name == data['status'],
      orElse: () => WatchStatus.planToWatch,
    );

    final item = WatchlistItem(
      seriesId: (data['seriesId'] as num).toInt(),
      title: data['title'] as String,
      posterPath: data['posterPath'] as String?,
      year: data['year'] as String,
      rating: (data['rating'] as num?)?.toDouble(),
      genres:
          (data['genres'] as List<dynamic>?)?.whereType<String>().toList() ??
          const [],
      watchlistAddedAt: isFavourite ? null : decodeAddedAt(data['addedAt']),
      favouriteAddedAt: isFavourite ? decodeAddedAt(data['addedAt']) : null,
      status: savedStatus,
      totalEpisodes: (data['totalEpisodes'] as num?)?.toInt() ?? 0,
      episodeRuntimeMinutes:
          (data['episodeRuntimeMinutes'] as num?)?.toInt() ??
          defaultEpisodeRuntimeMinutes,
      isEnded: data['isEnded'] as bool? ?? false,
      hasUpcomingEpisodes: data['hasUpcomingEpisodes'] as bool? ?? false,
      watchedEpisodes: decodeEpisodes(data['watchedEpisodes']),
    );

    item._unwatchedEpisodes.addAll(decodeEpisodes(data['unwatchedEpisodes']));

    item._knownEpisodesBySeason.addAll(
      decodeEpisodes(data['knownEpisodesBySeason']),
    );

    item._allEpisodesWatched = data['allEpisodesWatched'] as bool? ?? false;

    item._hasEpisodeCatalogSnapshot =
        data['hasEpisodeCatalogSnapshot'] as bool? ?? false;

    return item;
  }
}
