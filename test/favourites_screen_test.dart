import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'package:bingelist/core/services/tmdb_service.dart';
import 'package:bingelist/features/favourites/presentation/screens/favourites_screen.dart';
import 'package:bingelist/features/main/presentation/screens/providers/watchlist_provider.dart';
import 'package:bingelist/features/watchlist/presentation/screens/data/models/watchlist_item.dart';

void main() {
  testWidgets('shows details and confirms before removing a favourite', (
    tester,
  ) async {
    final provider = WatchlistProvider();
    provider.addToFavourites(_exampleFavourite());

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: FavouritesScreen()),
      ),
    );

    expect(find.text('Example Series'), findsOneWidget);
    expect(find.text('2024'), findsOneWidget);
    expect(find.text('8.7'), findsOneWidget);
    expect(find.byKey(const ValueKey('favourite-4242')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('remove-favourite-4242')));
    await tester.pumpAndSettle();

    expect(find.text('Remove favourite?'), findsOneWidget);
    expect(provider.favouriteItems, hasLength(1));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(provider.favouriteItems, hasLength(1));

    await tester.tap(find.byKey(const ValueKey('remove-favourite-4242')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();

    expect(provider.favouriteItems, isEmpty);
    expect(
      find.text('No favourites yet. Add a series from its details.'),
      findsOneWidget,
    );
  });

  testWidgets('opens series details and back returns to favourites', (
    tester,
  ) async {
    final provider = WatchlistProvider()..addToFavourites(_exampleFavourite());

    TMDBService createService() {
      return TMDBService(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'name': 'Example Series',
              'overview': 'Series overview.',
              'poster_path': null,
              'backdrop_path': null,
              'first_air_date': '2024-01-01',
              'vote_average': 8.7,
              'status': 'Ended',
              'genres': [],
              'seasons': [],
            }),
            200,
          ),
        ),
      );
    }

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          home: FavouritesScreen(tmdbServiceFactory: createService),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('open-favourite-4242')));
    await tester.pumpAndSettle();
    expect(find.text('Series overview.'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    expect(find.text('Favourites'), findsOneWidget);
    expect(find.text('Example Series'), findsOneWidget);
    expect(provider.favouriteItems, hasLength(1));
  });

  testWidgets('newly released episodes return a completed series to Watching', (
    tester,
  ) async {
    final provider = WatchlistProvider();
    final item = _exampleFavourite();
    provider.addToWatchlist(item);
    provider.updateSeriesProgress(
      item.seriesId,
      releasedEpisodeCount: 3,
      isEnded: true,
      releasedEpisodesBySeason: {
        1: {1, 2},
        2: {1},
      },
    );
    provider.updateStatus(item.seriesId, WatchStatus.completed);
    provider.addToFavourites(item);

    TMDBService createService() {
      return TMDBService(
        client: MockClient((request) async {
          if (request.url.path == '/3/tv/4242/season/1') {
            return http.Response(
              jsonEncode({
                'episodes': [
                  {'episode_number': 1, 'name': 'Episode 1'},
                  {'episode_number': 2, 'name': 'Episode 2'},
                ],
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'name': 'Example Series',
              'overview': 'Series overview.',
              'poster_path': null,
              'backdrop_path': null,
              'first_air_date': '2024-01-01',
              'vote_average': 8.7,
              'status': 'Returning Series',
              'last_episode_to_air': {'season_number': 3, 'episode_number': 2},
              'genres': [],
              'seasons': [
                {'season_number': 1, 'name': 'Season 1', 'episode_count': 2},
                {'season_number': 2, 'name': 'Season 2', 'episode_count': 1},
                {'season_number': 3, 'name': 'Season 3', 'episode_count': 2},
              ],
            }),
            200,
          );
        }),
      );
    }

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          home: FavouritesScreen(tmdbServiceFactory: createService),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('open-favourite-4242')));
    await tester.pumpAndSettle();

    expect(item.status, WatchStatus.watching);
    expect(item.watchedEpisodeCount, 3);
    expect(item.progress, 0.6);
    expect(item.isEpisodeWatched(1, 2), isTrue);
    expect(item.isEpisodeWatched(3, 1), isFalse);
    expect(item.isEpisodeWatched(3, 2), isFalse);
  });
}

WatchlistItem _exampleFavourite() {
  return WatchlistItem(
    seriesId: 4242,
    title: 'Example Series',
    posterPath: '/example.jpg',
    year: '2024',
    rating: 8.7,
  );
}
