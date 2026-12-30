import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:bingelist/core/services/tmdb_service.dart';
import 'package:bingelist/features/main/presentation/screens/providers/watchlist_provider.dart';
import 'package:bingelist/features/watchlist/presentation/screens/data/models/watchlist_item.dart';

void main() {
  test(
    'sync marks an announced season caught up and released episodes unwatched',
    () async {
      var requestCount = 0;
      var details = _seriesDetails(
        seasonFiveEpisodeCount: 0,
        seasonFiveAirDate: DateTime.now().add(const Duration(days: 30)),
        lastSeasonNumber: 4,
        lastEpisodeNumber: 1,
      );

      TMDBService createService() {
        return TMDBService(
          client: MockClient((_) async {
            requestCount++;
            return http.Response(jsonEncode(details), 200);
          }),
        );
      }

      final provider = WatchlistProvider(tmdbServiceFactory: createService);
      final item = WatchlistItem(
        seriesId: 4242,
        title: 'Example Series',
        posterPath: null,
        year: '2024',
        rating: 8.7,
        status: WatchStatus.completed,
        totalEpisodes: 4,
        isEnded: true,
      );
      provider.addToWatchlist(item);
      provider.updateSeriesProgress(
        item.seriesId,
        releasedEpisodeCount: 4,
        isEnded: true,
        releasedEpisodesBySeason: {
          1: {1},
          2: {1},
          3: {1},
          4: {1},
        },
      );

      expect(await provider.syncSeriesReleases(), 0);
      expect(item.status, WatchStatus.watching);
      expect(item.isCaughtUp, isTrue);
      expect(item.progress, 1.0);
      expect(requestCount, 1);

      await provider.syncSeriesReleases();
      expect(requestCount, 1);

      details = _seriesDetails(
        seasonFiveEpisodeCount: 1,
        seasonFiveAirDate: DateTime.now().subtract(const Duration(days: 1)),
        lastSeasonNumber: 5,
        lastEpisodeNumber: 1,
      );
      expect(await provider.syncSeriesReleases(force: true), 0);
      expect(item.status, WatchStatus.watching);
      expect(item.totalEpisodes, 5);
      expect(item.watchedEpisodeCount, 4);
      expect(item.progress, 0.8);
      expect(item.isEpisodeWatched(5, 1), isFalse);

      provider.toggleEpisode(item.seriesId, 5, 1);
      expect(item.isCaughtUp, isTrue);
      expect(item.progress, 1.0);
    },
  );
}

Map<String, dynamic> _seriesDetails({
  required int seasonFiveEpisodeCount,
  required DateTime seasonFiveAirDate,
  required int lastSeasonNumber,
  required int lastEpisodeNumber,
}) {
  return {
    'status': 'Returning Series',
    'last_episode_to_air': {
      'season_number': lastSeasonNumber,
      'episode_number': lastEpisodeNumber,
    },
    'seasons': [
      for (var seasonNumber = 1; seasonNumber <= 4; seasonNumber++)
        {
          'season_number': seasonNumber,
          'episode_count': 1,
          'air_date': '2020-01-01',
        },
      {
        'season_number': 5,
        'episode_count': seasonFiveEpisodeCount,
        'air_date': seasonFiveAirDate.toIso8601String(),
      },
    ],
  };
}
