enum WatchStatus { watching, completed, planToWatch, onHold }

class WatchlistItem {
  final int seriesId;
  final String title;
  final String? posterPath;
  final String year;
  final double? rating;

  WatchStatus status;

  // Episode tracking information
  int totalEpisodes;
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
    this.status = WatchStatus.planToWatch,
    this.totalEpisodes = 0,
    this.isEnded = false,
    this.hasUpcomingEpisodes = false,
    Map<int, Set<int>>? watchedEpisodes,
  }) : watchedEpisodes = watchedEpisodes ?? {} {
    if (status == WatchStatus.completed) {
      _allEpisodesWatched = true;
    }
  }

  // Number of watched episodes
  int get watchedEpisodeCount {
    if (_allEpisodesWatched) {
      final unwatchedCount = _unwatchedEpisodes.values.fold(
        0,
        (count, episodes) => count + episodes.length,
      );
      return (totalEpisodes - unwatchedCount).clamp(0, totalEpisodes).toInt();
    }

    return watchedEpisodes.values.fold(
      0,
      (count, episodes) => count + episodes.length,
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
}
