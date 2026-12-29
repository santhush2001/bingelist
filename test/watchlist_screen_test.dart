import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:bingelist/features/main/presentation/screens/providers/watchlist_provider.dart';
import 'package:bingelist/features/watchlist/presentation/screens/data/models/watchlist_item.dart';
import 'package:bingelist/features/watchlist/presentation/screens/watchlist_screen.dart';

void main() {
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

    await tester.tap(find.byKey(const ValueKey('filter-Dropped')));
    await tester.pumpAndSettle();

    expect(find.text('The Office'), findsOneWidget);
    expect(find.text('Breaking Bad'), findsNothing);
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

    await tester.tap(find.byKey(const ValueKey('filter-Watching')));
    await tester.pumpAndSettle();

    expect(find.text('Dark'), findsOneWidget);
    expect(find.text('Breaking Bad'), findsOneWidget);
  });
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
    ),
  );
  provider.addToWatchlist(
    WatchlistItem(
      seriesId: 3,
      title: 'The Office',
      posterPath: null,
      year: '2005',
      rating: 9.0,
      status: WatchStatus.dropped,
    ),
  );
  return provider;
}
