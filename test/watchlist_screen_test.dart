import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'package:bingelist/core/services/tmdb_service.dart';
import 'package:bingelist/features/main/presentation/screens/providers/watchlist_provider.dart';
import 'package:bingelist/features/series_details/presentation/screens/series_details_screen.dart';
import 'package:bingelist/features/watchlist/presentation/screens/data/models/watchlist_item.dart';
import 'package:bingelist/features/watchlist/presentation/screens/watchlist_screen.dart';

void main() {
  testWidgets('shows each saved genre on the watchlist card', (tester) async {
    final provider = WatchlistProvider()
      ..addToWatchlist(
        WatchlistItem(
          seriesId: 4242,
          title: 'Example Series',
          posterPath: null,
          year: '2024',
          rating: 8.7,
          genres: ['Drama', 'Crime'],
        ),
      );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: WatchlistScreen()),
      ),
    );

    expect(find.text('Drama'), findsOneWidget);
    expect(find.text('Crime'), findsOneWidget);
  });

  testWidgets('watchlist title and poster open series details', (tester) async {
    final provider = WatchlistProvider()
      ..addToWatchlist(
        WatchlistItem(
          seriesId: 4242,
          title: 'Example Series',
          posterPath: null,
          year: '2024',
          rating: 8.7,
        ),
      );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          home: WatchlistScreen(tmdbServiceFactory: _detailsService),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('open-watchlist-title-4242')));
    await tester.pumpAndSettle();
    expect(find.text('Series overview.'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('open-watchlist-poster-4242')));
    await tester.pumpAndSettle();
    expect(find.byType(SeriesDetailsScreen), findsOneWidget);
    expect(find.text('Series overview.'), findsOneWidget);
  });

  test('completed status tracks all episodes across metadata refreshes', () {
    final watchlist = WatchlistProvider();
    final item = WatchlistItem(
      seriesId: 9,
      title: 'Completed Series',
      posterPath: null,
      year: '2024',
      rating: 8.0,
    );
    watchlist.addToWatchlist(item);
    watchlist.updateSeriesProgress(
      9,
      releasedEpisodeCount: 3,
      isEnded: true,
      releasedEpisodesBySeason: {
        1: {1, 2},
        2: {1},
      },
    );
    watchlist.updateStatus(9, WatchStatus.completed);

    expect(item.status, WatchStatus.completed);
    expect(item.watchedEpisodeCount, 3);
    expect(item.progress, 1.0);
    expect(item.isEpisodeWatched(1, 1), isTrue);
    expect(item.isEpisodeWatched(1, 3), isTrue);

    watchlist.updateSeriesProgress(
      9,
      releasedEpisodeCount: 5,
      isEnded: false,
      releasedEpisodesBySeason: {
        1: {1, 2},
        2: {1},
        3: {1, 2},
      },
    );
    expect(item.status, WatchStatus.watching);
    expect(item.watchedEpisodeCount, 3);
    expect(item.progress, 0.6);
    expect(item.isEpisodeWatched(1, 2), isTrue);
    expect(item.isEpisodeWatched(3, 1), isFalse);
    expect(item.isEpisodeWatched(3, 2), isFalse);

    watchlist.toggleEpisode(9, 1, 1);
    expect(item.status, WatchStatus.watching);
    expect(item.watchedEpisodeCount, 2);
    expect(item.isEpisodeWatched(1, 1), isFalse);
    watchlist.toggleEpisode(9, 1, 1);
    expect(item.watchedEpisodeCount, 3);
    expect(item.isEpisodeWatched(1, 1), isTrue);

    watchlist.toggleEpisode(9, 3, 1);
    watchlist.toggleEpisode(9, 3, 2);
    expect(item.status, WatchStatus.watching);
    expect(item.isCaughtUp, isTrue);
    expect(item.progress, 1.0);
  });

  testWidgets('ongoing series stays Watching when caught up and refreshes', (
    tester,
  ) async {
    final watchlist = WatchlistProvider();
    final item = WatchlistItem(
      seriesId: 7,
      title: 'Ongoing Series',
      posterPath: null,
      year: '2024',
      rating: 8.0,
      status: WatchStatus.watching,
      totalEpisodes: 2,
      watchedEpisodes: {
        1: {1, 2},
      },
    );
    watchlist.addToWatchlist(item);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: watchlist,
        child: const MaterialApp(home: WatchlistScreen()),
      ),
    );

    expect(item.status, WatchStatus.watching);
    expect(find.text('Caught up'), findsOneWidget);
    expect(
      tester
          .widget<LinearProgressIndicator>(
            find.byKey(const ValueKey('progress-indicator-7')),
          )
          .color,
      const Color(0xFF70A7E8),
    );

    watchlist.updateSeriesProgress(7, releasedEpisodeCount: 3, isEnded: false);
    await tester.pumpAndSettle();

    expect(item.totalEpisodes, 3);
    expect(item.status, WatchStatus.watching);
    expect(find.text('Caught up'), findsNothing);
    expect(find.text('67%'), findsOneWidget);

    watchlist.updateSeriesProgress(7, releasedEpisodeCount: 2, isEnded: true);
    await tester.pumpAndSettle();

    expect(item.status, WatchStatus.completed);
  });

  testWidgets('filters the shared collection by status', (tester) async {
    final watchlist = _createWatchlist();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: watchlist,
        child: const MaterialApp(home: WatchlistScreen()),
      ),
    );

    expect(find.text('3'), findsOneWidget);
    expect(find.text('Breaking Bad'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('filter-Completed')));
    await tester.pumpAndSettle();

    expect(find.text('The Office'), findsOneWidget);
    expect(find.text('Breaking Bad'), findsNothing);
    expect(find.text('100%'), findsOneWidget);
    expect(
      tester
          .widget<LinearProgressIndicator>(
            find.byKey(const ValueKey('progress-indicator-3')),
          )
          .value,
      1.0,
    );
    expect(
      tester
          .widget<LinearProgressIndicator>(
            find.byKey(const ValueKey('progress-indicator-3')),
          )
          .color,
      const Color(0xFF55C995),
    );
  });

  testWidgets('updates the shared series status from its card menu', (
    tester,
  ) async {
    final watchlist = _createWatchlist();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: watchlist,
        child: const MaterialApp(home: WatchlistScreen()),
      ),
    );

    await tester.drag(find.byType(ListView).last, const Offset(0, -240));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Change status for Dark'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('status-option-Watching')));
    await tester.pumpAndSettle();

    expect(
      watchlist.items.firstWhere((item) => item.title == 'Dark').status,
      WatchStatus.watching,
    );
    expect(find.byKey(const ValueKey('track-episodes-2')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('filter-Watching')));
    await tester.pumpAndSettle();

    expect(find.text('Dark'), findsOneWidget);
    expect(find.text('Breaking Bad'), findsOneWidget);

    await tester.tap(find.byTooltip('Change status for Dark'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('status-option-Completed')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('filter-All')));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<LinearProgressIndicator>(
            find.byKey(const ValueKey('progress-indicator-2')),
          )
          .value,
      1.0,
    );
    expect(find.byKey(const ValueKey('track-episodes-2')), findsOneWidget);
  });
}

TMDBService _detailsService() {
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

WatchlistProvider _createWatchlist() {
  final provider = WatchlistProvider();
  provider.addToWatchlist(
    WatchlistItem(
      seriesId: 1,
      title: 'Breaking Bad',
      posterPath: null,
      year: '2008',
      rating: 9.5,
      status: WatchStatus.watching,
    ),
  );
  provider.addToWatchlist(
    WatchlistItem(
      seriesId: 2,
      title: 'Dark',
      posterPath: null,
      year: '2017',
      rating: 8.7,
      totalEpisodes: 15,
      watchedEpisodes: {
        1: {1, 2},
      },
    ),
  );
  provider.addToWatchlist(
    WatchlistItem(
      seriesId: 3,
      title: 'The Office',
      posterPath: null,
      year: '2005',
      rating: 9.0,
      status: WatchStatus.completed,
      totalEpisodes: 15,
    ),
  );
  return provider;
}
