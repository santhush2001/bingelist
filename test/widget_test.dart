import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:bingelist/core/services/tmdb_service.dart';
import 'package:bingelist/features/discover/presentation/screens/discover_screen.dart';
import 'package:bingelist/features/main/presentation/screens/providers/watchlist_provider.dart';
import 'package:bingelist/features/watchlist/presentation/screens/data/models/watchlist_item.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('selected series opens its TMDB details and episodes', (
    WidgetTester tester,
  ) async {
    final requestedPaths = <String>[];
    final watchlistProvider = WatchlistProvider();

    TMDBService createService() {
      return TMDBService(
        client: MockClient((request) async {
          requestedPaths.add(request.url.path);
          switch (request.url.path) {
            case '/3/trending/tv/week':
              return http.Response(
                jsonEncode({
                  'results': [
                    {
                      'id': 4242,
                      'name': 'Example Series',
                      'poster_path': null,
                      'vote_average': 8.7,
                      'first_air_date': '2024-01-01',
                    },
                  ],
                }),
                200,
              );
            case '/3/tv/4242':
              return http.Response(
                jsonEncode({
                  'name': 'Example Series',
                  'overview': 'Dynamically loaded overview.',
                  'poster_path': null,
                  'backdrop_path': null,
                  'first_air_date': '2024-01-01',
                  'vote_average': 8.7,
                  'genres': [],
                  'seasons': [
                    {'season_number': 1, 'name': 'Season 1'},
                  ],
                }),
                200,
              );
            case '/3/tv/4242/season/1':
              return http.Response(
                jsonEncode({
                  'episodes': [
                    {
                      'episode_number': 1,
                      'name': 'Pilot Episode',
                      'runtime': 45,
                    },
                  ],
                }),
                200,
              );
            default:
              return http.Response('{}', 404);
          }
        }),
      );
    }

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: watchlistProvider,
        child: MaterialApp(
          home: DiscoverScreen(tmdbServiceFactory: createService),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Example Series'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Example Series'));
    await tester.pumpAndSettle();

    expect(find.text('Dynamically loaded overview.'), findsOneWidget);
    expect(find.text('8.7/10'), findsOneWidget);
    expect(find.text('Pilot Episode'), findsOneWidget);
    expect(requestedPaths, contains('/3/tv/4242'));
    expect(requestedPaths, contains('/3/tv/4242/season/1'));

    await tester.tap(find.text('Add to Watchlist'));
    await tester.pumpAndSettle();

    expect(watchlistProvider.items, hasLength(1));
    expect(
      watchlistProvider.items.single,
      isA<WatchlistItem>()
          .having((item) => item.seriesId, 'seriesId', 4242)
          .having((item) => item.title, 'title', 'Example Series')
          .having((item) => item.year, 'year', '2024')
          .having((item) => item.rating, 'rating', 8.7),
    );
  });
}
