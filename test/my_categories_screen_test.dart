import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:bingelist/features/main/presentation/screens/providers/watchlist_provider.dart';
import 'package:bingelist/features/profile/presentation/screens/my_categories_screen.dart';
import 'package:bingelist/features/watchlist/presentation/screens/data/models/watchlist_item.dart';

void main() {
  testWidgets('groups watchlist series under each of their genres', (
    tester,
  ) async {
    final provider = WatchlistProvider()
      ..addToWatchlist(
        WatchlistItem(
          seriesId: 1396,
          title: 'Breaking Bad',
          posterPath: null,
          year: '2008',
          rating: 9.5,
          genres: ['Drama', 'Crime'],
        ),
      )
      ..addToWatchlist(
        WatchlistItem(
          seriesId: 1398,
          title: 'The Sopranos',
          posterPath: null,
          year: '1999',
          rating: 9.2,
          genres: ['Crime'],
        ),
      );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: MyCategoriesScreen()),
      ),
    );

    expect(find.text('Crime (2)'), findsOneWidget);
    expect(find.text('Drama (1)'), findsOneWidget);
    expect(find.text('Breaking Bad'), findsNWidgets(2));
    expect(find.text('The Sopranos'), findsOneWidget);
  });
}
