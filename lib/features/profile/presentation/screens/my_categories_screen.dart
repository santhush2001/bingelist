import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:bingelist/core/theme/app_colors.dart';
import 'package:bingelist/core/theme/app_text_styles.dart';
import 'package:bingelist/features/main/presentation/screens/providers/watchlist_provider.dart';
import 'package:bingelist/features/series_details/presentation/screens/series_details_screen.dart';
import 'package:bingelist/features/watchlist/presentation/screens/data/models/watchlist_item.dart';

class MyCategoriesScreen extends StatelessWidget {
  const MyCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final categories = <String, List<WatchlistItem>>{};
    for (final item in context.watch<WatchlistProvider>().items) {
      for (final genre in item.genres) {
        categories.putIfAbsent(genre, () => []).add(item);
      }
    }

    final genreNames = categories.keys.toList()
      ..sort(
        (first, second) => first.toLowerCase().compareTo(second.toLowerCase()),
      );

    return Scaffold(
      appBar: AppBar(title: const Text('My Categories')),
      body: genreNames.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Your watchlist does not have any series categories yet.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMedium,
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              itemCount: genreNames.length,
              itemBuilder: (context, index) {
                final genre = genreNames[index];
                final items = categories[genre]!
                  ..sort(
                    (first, second) => first.title.toLowerCase().compareTo(
                      second.title.toLowerCase(),
                    ),
                  );

                return Card(
                  color: AppColors.surface,
                  margin: const EdgeInsets.only(bottom: 14),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 6,
                          ),
                          child: Text(
                            '$genre (${items.length})',
                            style: AppTextStyles.titleLarge,
                          ),
                        ),
                        for (final item in items)
                          ListTile(
                            key: ValueKey('category-$genre-${item.seriesId}'),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 4,
                            ),
                            leading: _CategoryPoster(path: item.posterPath),
                            title: Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(item.year),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => SeriesDetailsScreen(
                                    seriesId: item.seriesId,
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _CategoryPoster extends StatelessWidget {
  const _CategoryPoster({required this.path});

  final String? path;

  @override
  Widget build(BuildContext context) {
    final posterUrl = path == null
        ? null
        : 'https://image.tmdb.org/t/p/w185$path';

    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        width: 40,
        height: 56,
        child: posterUrl == null
            ? const ColoredBox(
                color: AppColors.divider,
                child: Icon(
                  Icons.live_tv_outlined,
                  size: 20,
                  color: AppColors.secondaryText,
                ),
              )
            : Image.network(
                posterUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const ColoredBox(
                  color: AppColors.divider,
                  child: Icon(
                    Icons.live_tv_outlined,
                    size: 20,
                    color: AppColors.secondaryText,
                  ),
                ),
              ),
      ),
    );
  }
}
