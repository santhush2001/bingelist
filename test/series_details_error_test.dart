import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:bingelist/core/services/tmdb_service.dart';
import 'package:bingelist/features/main/presentation/screens/providers/watchlist_provider.dart';
import 'package:bingelist/features/series_details/presentation/screens/series_details_screen.dart';

void main() {
  testWidgets('series load errors do not overflow the screen', (tester) async {
    TMDBService createService() {
      return TMDBService(
        client: MockClient((_) async => http.Response('', 500)),
      );
    }

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => WatchlistProvider(),
        child: MaterialApp(
          home: SeriesDetailsScreen(
            seriesId: 42,
            tmdbServiceFactory: createService,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Unable to load series.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
