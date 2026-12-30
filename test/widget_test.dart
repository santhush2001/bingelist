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
                  'status': 'Ended',
                  'genres': [],
                  'seasons': [
                    {
                      'season_number': 1,
                      'name': 'Season 1',
                      'episode_count': 1,
                    },
                    {
                      'season_number': 2,
                      'name': 'Season 2',
                      'episode_count': 1,
                    },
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
            case '/3/tv/4242/season/2':
              return http.Response(
                jsonEncode({
                  'episodes': [
                    {
                      'episode_number': 1,
                      'name': 'Second Season Pilot',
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

    final favouriteButton = find.byKey(const ValueKey('toggle-favourite-4242'));
    await tester.tap(favouriteButton);
    await tester.pumpAndSettle();
    expect(watchlistProvider.favouriteItems, hasLength(1));
    expect(watchlistProvider.favouriteItems.single.title, 'Example Series');
    expect(
      tester.widget<IconButton>(favouriteButton).tooltip,
      'Remove Example Series from favourites',
    );

    await tester.tap(favouriteButton);
    await tester.pumpAndSettle();
    expect(watchlistProvider.favouriteItems, isEmpty);

    await tester.tap(find.text('Add to Watchlist'));
    await tester.pumpAndSettle();

    expect(watchlistProvider.items, hasLength(1));
    final item = watchlistProvider.items.single;
    expect(
      item,
      isA<WatchlistItem>()
          .having((item) => item.seriesId, 'seriesId', 4242)
          .having((item) => item.title, 'title', 'Example Series')
          .having((item) => item.year, 'year', '2024')
          .having((item) => item.rating, 'rating', 8.7),
    );

    final seasonOneCheckbox = find.byKey(
      const ValueKey('episode-checkbox-1-1'),
    );
    expect(seasonOneCheckbox, findsOneWidget);
    await tester.ensureVisible(seasonOneCheckbox);
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(seasonOneCheckbox).value, isFalse);
    expect(
      tester
          .widget<CheckboxListTile>(
            find.byKey(const ValueKey('season-checkbox-1')),
          )
          .value,
      isFalse,
    );
    expect(
      tester.widget<Text>(find.text('Pilot Episode')).style?.decoration,
      TextDecoration.none,
    );

    await tester.tap(seasonOneCheckbox);
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(seasonOneCheckbox).value, isTrue);
    expect(item.isEpisodeWatched(1, 1), isTrue);
    expect(item.isEpisodeWatched(2, 1), isFalse);
    expect(item.status, WatchStatus.watching);
    expect(
      tester.widget<Text>(find.text('Pilot Episode')).style?.decoration,
      TextDecoration.lineThrough,
    );

    await tester.tap(find.text('Season 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Season 2').last);
    await tester.pumpAndSettle();

    final seasonTwoCheckbox = find.byKey(
      const ValueKey('episode-checkbox-2-1'),
    );
    expect(tester.widget<Checkbox>(seasonTwoCheckbox).value, isFalse);
    expect(
      tester
          .widget<CheckboxListTile>(
            find.byKey(const ValueKey('season-checkbox-2')),
          )
          .value,
      isFalse,
    );

    await tester.tap(find.byKey(const ValueKey('season-checkbox-2')));
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(seasonTwoCheckbox).value, isTrue);
    expect(item.isEpisodeWatched(1, 1), isTrue);
    expect(item.isEpisodeWatched(2, 1), isTrue);
    expect(item.status, WatchStatus.completed);

    await tester.tap(seasonTwoCheckbox);
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(seasonTwoCheckbox).value, isFalse);
    expect(item.status, WatchStatus.watching);
  });
}
