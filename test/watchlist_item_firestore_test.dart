import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bingelist/features/watchlist/presentation/screens/data/models/watchlist_item.dart';

void main() {
  test('decodes addedAt as a timestamp for each collection', () {
    final addedAt = DateTime.utc(2024, 1, 2);
    final data = {
      'seriesId': 42,
      'title': 'Example Series',
      'posterPath': null,
      'year': '2024',
      'rating': 8.5,
      'genres': ['Drama', 'Crime'],
      'episodeRuntimeMinutes': 52,
      'addedAt': Timestamp.fromDate(addedAt),
    };

    final watchlistItem = WatchlistItem.fromFirestore(data);
    final favouriteItem = WatchlistItem.fromFirestore(data, isFavourite: true);

    expect(watchlistItem.watchlistAddedAt?.isAtSameMomentAs(addedAt), isTrue);
    expect(watchlistItem.favouriteAddedAt, isNull);
    expect(favouriteItem.watchlistAddedAt, isNull);
    expect(favouriteItem.favouriteAddedAt?.isAtSameMomentAs(addedAt), isTrue);
    expect(watchlistItem.genres, ['Drama', 'Crime']);
    expect(watchlistItem.episodeRuntimeMinutes, 52);
  });

  test('Firestore serialization preserves completed episode progress', () {
    final addedAt = DateTime.utc(2024, 1, 2);
    final item = WatchlistItem(
      seriesId: 42,
      title: 'Example Series',
      posterPath: null,
      year: '2024',
      rating: 8.5,
      genres: ['Drama', 'Crime'],
      episodeRuntimeMinutes: 52,
      status: WatchStatus.completed,
      totalEpisodes: 3,
      isEnded: true,
      watchlistAddedAt: addedAt,
    );
    item.updateReleasedEpisodes({
      1: {1, 2},
    });
    item.updateReleasedEpisodes({
      1: {1, 2, 3},
    });

    final restored = WatchlistItem.fromFirestore(item.toFirestore());

    expect(restored.seriesId, 42);
    expect(restored.watchlistAddedAt, addedAt);
    expect(restored.genres, ['Drama', 'Crime']);
    expect(restored.episodeRuntimeMinutes, 52);
    expect(restored.status, WatchStatus.completed);
    expect(restored.isEpisodeWatched(1, 1), isTrue);
    expect(restored.isEpisodeWatched(1, 3), isFalse);
    expect(restored.hasUnwatchedEpisodes, isTrue);
    expect(
      restored.updateReleasedEpisodes({
        1: {1, 2, 3, 4},
      }),
      isTrue,
    );
    expect(restored.isEpisodeWatched(1, 4), isFalse);
  });
}
