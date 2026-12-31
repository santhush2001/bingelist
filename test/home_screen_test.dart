import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'package:bingelist/core/services/tmdb_service.dart';
import 'package:bingelist/features/home/presentation/screens/home_screen.dart';
import 'package:bingelist/features/main/presentation/screens/providers/watchlist_provider.dart';
import 'package:bingelist/features/reviews/data/models/series_review.dart';
import 'package:bingelist/features/reviews/data/repositories/series_reviews_repository.dart';
import 'package:bingelist/features/watchlist/presentation/screens/data/models/watchlist_item.dart';

void main() {
  testWidgets('watch time displays years after 365 days', (tester) async {
    final watchlist = WatchlistProvider()
      ..addToWatchlist(
        WatchlistItem(
          seriesId: 4242,
          title: 'Long Series',
          posterPath: null,
          year: '2024',
          rating: 8.0,
          episodeRuntimeMinutes: 365 * 24 * 60,
          watchedEpisodes: {
            1: {1},
          },
        ),
      );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: watchlist,
        child: MaterialApp(
          home: HomeScreen(
            tmdbServiceFactory: _serviceFactory,
            reviewsRepository: _MemoryReviewsDataSource([]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('home-stat-watch-time')),
        matching: find.text('1y 0d 0h'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('home header does not show refresh control', (tester) async {
    var trendingRequests = 0;
    TMDBService serviceFactory() {
      return TMDBService(
        client: MockClient((request) async {
          if (request.url.path == '/3/trending/tv/week') {
            trendingRequests++;
          }
          return http.Response(jsonEncode({'results': []}), 200);
        }),
      );
    }

    final watchlist = WatchlistProvider();
    final reviews = _MemoryReviewsDataSource([]);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: watchlist,
        child: MaterialApp(
          home: HomeScreen(
            tmdbServiceFactory: serviceFactory,
            reviewsRepository: reviews,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(trendingRequests, 1);
    expect(find.byKey(const ValueKey('refresh-home')), findsNothing);
    expect(find.byIcon(Icons.refresh), findsNothing);
  });

  testWidgets('home sections use watchlist, reviews, and TMDB data', (
    tester,
  ) async {
    final watchlist = WatchlistProvider()
      ..addToWatchlist(
        WatchlistItem(
          seriesId: 4242,
          title: 'Saved Series',
          posterPath: null,
          year: '2024',
          rating: 8.0,
          status: WatchStatus.watching,
          totalEpisodes: 4,
          episodeRuntimeMinutes: 50,
          watchedEpisodes: {
            1: {1, 2},
          },
          watchlistAddedAt: DateTime.utc(2024, 2, 1),
        ),
      )
      ..addToWatchlist(
        WatchlistItem(
          seriesId: 9821,
          title: 'Paused Series',
          posterPath: null,
          year: '2021',
          rating: 7.8,
          status: WatchStatus.onHold,
          totalEpisodes: 5,
          watchedEpisodes: {
            1: {1},
          },
          watchlistAddedAt: DateTime.utc(2024, 1, 1),
        ),
      );
    final reviews = _MemoryReviewsDataSource([
      const SeriesReview(
        seriesId: 4242,
        title: 'My Favorite',
        posterPath: null,
        year: '2024',
        personalRating: 9.7,
        review: '',
      ),
    ]);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: watchlist,
        child: MaterialApp(
          home: HomeScreen(
            tmdbServiceFactory: _serviceFactory,
            reviewsRepository: reviews,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome back!'), findsOneWidget);
    expect(find.text('Your Activity'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('home-stat-watch-time')),
        matching: find.text('2h 25m'),
      ),
      findsOneWidget,
    );
    expect(find.text('Continue Watching'), findsOneWidget);
    expect(find.text('Paused Series'), findsAtLeastNWidgets(2));
    expect(find.text('On hold · 1/5 episodes'), findsOneWidget);
    expect(find.text('Trending Series'), findsOneWidget);
    expect(find.text('Recently Added'), findsOneWidget);
    expect(find.text('Top Rated by You'), findsOneWidget);
    expect(find.text('Trending Example'), findsOneWidget);
    expect(find.text('Saved Series'), findsAtLeastNWidgets(2));
    expect(find.text('My Favorite'), findsOneWidget);
  });
}

TMDBService _serviceFactory() {
  return TMDBService(
    client: MockClient((request) async {
      if (request.url.path == '/3/trending/tv/week') {
        return http.Response(
          jsonEncode({
            'results': [
              {
                'id': 100,
                'name': 'Trending Example',
                'poster_path': null,
                'vote_average': 8.4,
              },
            ],
          }),
          200,
        );
      }
      return http.Response('{}', 404);
    }),
  );
}

class _MemoryReviewsDataSource implements SeriesReviewsDataSource {
  _MemoryReviewsDataSource(this.reviews);

  final List<SeriesReview> reviews;

  @override
  Future<void> deleteReview(int seriesId) async {}

  @override
  Future<void> saveReview(SeriesReview review) async {}

  @override
  Stream<SeriesReview?> watchReview(int seriesId) {
    final matchingReviews = reviews.where(
      (review) => review.seriesId == seriesId,
    );
    return Stream.value(matchingReviews.isEmpty ? null : matchingReviews.first);
  }

  @override
  Stream<List<SeriesReview>> watchReviews() => Stream.value(reviews);
}
