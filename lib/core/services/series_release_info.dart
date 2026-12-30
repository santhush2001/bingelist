class SeriesReleaseInfo {
  const SeriesReleaseInfo({
    required this.releasedEpisodeCount,
    required this.releasedEpisodesBySeason,
    required this.isEnded,
    required this.hasUpcomingEpisodes,
  });

  final int? releasedEpisodeCount;
  final Map<int, Set<int>> releasedEpisodesBySeason;
  final bool isEnded;
  final bool hasUpcomingEpisodes;

  bool get hasReleasedEpisodeData => releasedEpisodeCount != null;

  factory SeriesReleaseInfo.fromDetails(Map<String, dynamic> series) {
    final seasons = (series['seasons'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .where((season) => season['season_number'] is int)
        .toList();
    final isEnded =
        series['status'] == 'Ended' || series['status'] == 'Canceled';
    final lastEpisode = series['last_episode_to_air'];
    final lastSeasonValue = lastEpisode is Map<String, dynamic>
        ? lastEpisode['season_number']
        : null;
    final lastEpisodeValue = lastEpisode is Map<String, dynamic>
        ? lastEpisode['episode_number']
        : null;
    final int? lastSeasonNumber = lastSeasonValue is int
        ? lastSeasonValue
        : null;
    final int? lastEpisodeNumber = lastEpisodeValue is int
        ? lastEpisodeValue
        : null;
    final releasedEpisodesBySeason = <int, Set<int>>{};

    final hasLastEpisode =
        lastSeasonNumber != null && lastEpisodeNumber != null;
    for (final season in seasons) {
      final seasonNumber = season['season_number'] as int;
      final episodeCount = season['episode_count'];
      if (episodeCount is! int) continue;

      var releasedCount = 0;
      if (isEnded) {
        releasedCount = episodeCount;
      } else if (lastSeasonNumber != null && lastEpisodeNumber != null) {
        if (seasonNumber < lastSeasonNumber) {
          releasedCount = episodeCount;
        } else if (seasonNumber == lastSeasonNumber) {
          releasedCount = episodeCount < lastEpisodeNumber
              ? episodeCount
              : lastEpisodeNumber;
        }
      }

      if (releasedCount > 0) {
        releasedEpisodesBySeason[seasonNumber] = {
          for (var number = 1; number <= releasedCount; number++) number,
        };
      }
    }

    final latestReleasedSeason = releasedEpisodesBySeason.keys.fold<int>(
      0,
      (latest, seasonNumber) => seasonNumber > latest ? seasonNumber : latest,
    );
    final nextEpisode = series['next_episode_to_air'];
    final hasUpcomingEpisode =
        nextEpisode is Map<String, dynamic> &&
        _isFutureDate(nextEpisode['air_date']);
    final hasUpcomingSeason = seasons.any((season) {
      final seasonNumber = season['season_number'];
      return seasonNumber is int &&
          seasonNumber > latestReleasedSeason &&
          _isFutureDate(season['air_date']);
    });

    final releasedEpisodeCount = isEnded || hasLastEpisode
        ? releasedEpisodesBySeason.values.fold<int>(
            0,
            (total, episodes) => total + episodes.length,
          )
        : null;

    return SeriesReleaseInfo(
      releasedEpisodeCount: releasedEpisodeCount,
      releasedEpisodesBySeason: releasedEpisodesBySeason,
      isEnded: isEnded,
      hasUpcomingEpisodes: hasUpcomingEpisode || hasUpcomingSeason,
    );
  }

  static bool _isFutureDate(Object? value) {
    if (value is! String || value.isEmpty) return false;
    final date = DateTime.tryParse(value);
    return date != null && date.isAfter(DateTime.now());
  }
}
