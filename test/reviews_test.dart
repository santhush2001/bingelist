import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'package:bingelist/core/services/tmdb_service.dart';
import 'package:bingelist/core/utils/review_sort.dart';
import 'package:bingelist/features/main/presentation/screens/providers/watchlist_provider.dart';
import 'package:bingelist/features/reviews/data/models/series_review.dart';
import 'package:bingelist/features/reviews/data/repositories/series_reviews_repository.dart';
import 'package:bingelist/features/reviews/presentation/screens/my_ratings_screen.dart';
import 'package:bingelist/features/series_details/presentation/screens/series_details_screen.dart';

void main() {
  test('sorts reviews by each requested option', () {
    final oldLow = _review(
      id: 1,
      title: 'Bravo',
      rating: 6.5,
      updatedAt: DateTime.utc(2024, 1, 1),
    );
    final recentHigh = _review(
      id: 2,
      title: 'Alpha',
      rating: 9.7,
      updatedAt: DateTime.utc(2024, 1, 3),
    );
    final middle = _review(
      id: 3,
      title: 'Charlie',
      rating: 8.5,
      updatedAt: DateTime.utc(2024, 1, 2),
    );
    final reviews = [oldLow, recentHigh, middle];

    List<int> sortedIds(ReviewSortOption option) {
      return sortSeriesReviews(
        reviews,
        option: option,
      ).map((review) => review.seriesId).toList();
    }

    expect(sortedIds(ReviewSortOption.highestRating), [2, 3, 1]);
    expect(sortedIds(ReviewSortOption.lowestRating), [1, 3, 2]);
    expect(sortedIds(ReviewSortOption.aToZ), [2, 1, 3]);
    expect(sortedIds(ReviewSortOption.zToA), [3, 1, 2]);
    expect(sortedIds(ReviewSortOption.recentlyRated), [2, 3, 1]);
    expect(sortedIds(ReviewSortOption.oldestRated), [1, 3, 2]);
    expect(reviews, [oldLow, recentHigh, middle]);
  });

  testWidgets('saves and edits a rating with an optional review', (
    tester,
  ) async {
    final repository = _MemoryReviewsDataSource();
    final watchlist = WatchlistProvider();
    addTearDown(() {
      repository.close();
      watchlist.dispose();
    });

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: watchlist,
        child: MaterialApp(
          home: SeriesDetailsScreen(
            seriesId: 4242,
            tmdbServiceFactory: _detailsService,
            reviewsRepository: repository,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final slider = tester.widget<Slider>(
      find.byKey(const ValueKey('personal-rating-slider')),
    );
    slider.onChanged!(9.7);
    await tester.pump();
    await tester.enterText(
      find.byKey(const ValueKey('series-review-input')),
      'A great series.',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('save-series-review')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('save-series-review')));
    await tester.pumpAndSettle();

    expect(repository.items[4242]?.personalRating, 9.7);
    expect(repository.items[4242]?.review, 'A great series.');

    final createdAt = repository.items[4242]!.createdAt;
    final updatedSlider = tester.widget<Slider>(
      find.byKey(const ValueKey('personal-rating-slider')),
    );
    updatedSlider.onChanged!(8.5);
    await tester.pump();
    await tester.enterText(
      find.byKey(const ValueKey('series-review-input')),
      '',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('save-series-review')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('save-series-review')));
    await tester.pumpAndSettle();

    expect(repository.items, hasLength(1));
    expect(repository.items[4242]?.personalRating, 8.5);
    expect(repository.items[4242]?.review, isEmpty);
    expect(repository.items[4242]?.createdAt, createdAt);

    await tester.ensureVisible(
      find.byKey(const ValueKey('delete-series-review')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('delete-series-review')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(repository.items, isEmpty);
  });

  testWidgets('My Ratings displays series and can change sorting', (
    tester,
  ) async {
    final repository = _MemoryReviewsDataSource()
      ..items.addAll({
        1: _review(
          id: 1,
          title: 'Bravo',
          rating: 6.5,
          updatedAt: DateTime.utc(2024, 1, 1),
        ),
        2: _review(
          id: 2,
          title: 'Alpha',
          rating: 9.7,
          updatedAt: DateTime.utc(2024, 1, 3),
        ),
      });
    addTearDown(repository.close);
    final watchlist = WatchlistProvider();
    addTearDown(watchlist.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: watchlist,
        child: MaterialApp(
          home: MyRatingsScreen(
            reviewsRepository: repository,
            tmdbServiceFactory: _detailsService,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Alpha'), findsOneWidget);
    expect(find.text('2024'), findsNWidgets(2));
    expect(find.text('9.7/10'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Alpha')).dy,
      lessThan(tester.getTopLeft(find.text('Bravo')).dy),
    );

    await tester.tap(find.byKey(const ValueKey('review-sort-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lowest Rating').last);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Bravo')).dy,
      lessThan(tester.getTopLeft(find.text('Alpha')).dy),
    );

    await tester.tap(find.byKey(const ValueKey('review-sort-dropdown')));
    await tester.pumpAndSettle();
    expect(find.text('Oldest Rated'), findsOneWidget);
    await tester.tap(find.text('Oldest Rated'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('open-rated-series-2')));
    await tester.pumpAndSettle();
    expect(find.text('Series overview.'), findsOneWidget);
    expect(find.text('Update Rating'), findsOneWidget);
  });
}

SeriesReview _review({
  required int id,
  required String title,
  required double rating,
  required DateTime updatedAt,
}) {
  return SeriesReview(
    seriesId: id,
    title: title,
    posterPath: null,
    year: '2024',
    personalRating: rating,
    review: '',
    createdAt: updatedAt,
    updatedAt: updatedAt,
  );
}

TMDBService _detailsService() {
  return TMDBService(
    client: MockClient(
      (_) async => http.Response(
        jsonEncode({
          'name': 'Example Series',
          'overview': 'Series overview.',
          'poster_path': '/poster.jpg',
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

class _MemoryReviewsDataSource implements SeriesReviewsDataSource {
  final Map<int, SeriesReview> items = {};
  final List<SeriesReview> savedReviews = [];
  final _reviewsController = StreamController<List<SeriesReview>>.broadcast();
  final Map<int, StreamController<SeriesReview?>> _reviewControllers = {};

  @override
  Stream<List<SeriesReview>> watchReviews() {
    return Stream.multi((controller) {
      controller.add(items.values.toList());
      final subscription = _reviewsController.stream.listen(
        controller.add,
        onError: controller.addError,
      );
      controller.onCancel = subscription.cancel;
    });
  }

  @override
  Stream<SeriesReview?> watchReview(int seriesId) {
    return Stream.multi((controller) {
      controller.add(items[seriesId]);
      final updates = _reviewControllers.putIfAbsent(
        seriesId,
        StreamController<SeriesReview?>.broadcast,
      );
      final subscription = updates.stream.listen(
        controller.add,
        onError: controller.addError,
      );
      controller.onCancel = subscription.cancel;
    });
  }

  @override
  Future<void> saveReview(SeriesReview review) async {
    savedReviews.add(review);
    final existing = items[review.seriesId];
    final updated = SeriesReview(
      seriesId: review.seriesId,
      title: review.title,
      year: review.year,
      posterPath: review.posterPath,
      personalRating: review.personalRating,
      review: review.review,
      createdAt: existing?.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
    );
    items[review.seriesId] = updated;
    _emit(updated);
  }

  @override
  Future<void> deleteReview(int seriesId) async {
    items.remove(seriesId);
    _emit(null, seriesId: seriesId);
  }

  void _emit(SeriesReview? review, {int? seriesId}) {
    _reviewsController.add(items.values.toList());
    final id = seriesId ?? review!.seriesId;
    _reviewControllers[id]?.add(review);
  }

  Future<void> close() async {
    await _reviewsController.close();
    for (final controller in _reviewControllers.values) {
      await controller.close();
    }
  }
}
