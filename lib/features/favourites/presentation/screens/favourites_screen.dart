import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:bingelist/core/theme/app_colors.dart';
import 'package:bingelist/core/theme/app_text_styles.dart';
import 'package:bingelist/core/services/tmdb_service.dart';
import 'package:bingelist/core/utils/series_sort.dart';
import 'package:bingelist/core/widgets/series_sort_dropdown.dart';
import 'package:bingelist/features/main/presentation/screens/providers/watchlist_provider.dart';
import 'package:bingelist/features/series_details/presentation/screens/series_details_screen.dart';
import 'package:bingelist/features/watchlist/presentation/screens/data/models/watchlist_item.dart';

class FavouritesScreen extends StatefulWidget {
  const FavouritesScreen({this.tmdbServiceFactory, super.key});

  final TMDBService Function()? tmdbServiceFactory;

  @override
  State<FavouritesScreen> createState() => _FavouritesScreenState();
}

class _FavouritesScreenState extends State<FavouritesScreen> {
  SeriesSortOption _sortOption = SeriesSortOption.recentlyAdded;

  @override
  Widget build(BuildContext context) {
    final favourites = sortSeriesItems(
      context.watch<WatchlistProvider>().favouriteItems,
      option: _sortOption,
      addedAt: (item) => item.favouriteAddedAt,
    );

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Favourites', style: AppTextStyles.displayLarge),
                  const SizedBox(height: 8),
                  Text(
                    '${favourites.length} saved series',
                    style: AppTextStyles.bodyMedium,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Row(
                children: [
                  Text('Sort by', style: AppTextStyles.bodyMedium),
                  const Spacer(),
                  SeriesSortDropdown(
                    value: _sortOption,
                    onChanged: (option) {
                      setState(() {
                        _sortOption = option;
                      });
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: favourites.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.favorite_border,
                              size: 48,
                              color: AppColors.secondaryText,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'No favourites yet. Add a series from its details.',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                      itemCount: favourites.length,
                      itemBuilder: (context, index) {
                        final item = favourites[index];
                        return _FavouriteCard(
                          item: item,
                          tmdbServiceFactory: widget.tmdbServiceFactory,
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FavouriteCard extends StatelessWidget {
  const _FavouriteCard({required this.item, required this.tmdbServiceFactory});

  final WatchlistItem item;
  final TMDBService Function()? tmdbServiceFactory;

  Future<void> _confirmRemove(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove favourite?'),
        content: Text('Remove ${item.title} from your favourites?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      context.read<WatchlistProvider>().removeFromFavourites(item.seriesId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      key: ValueKey('favourite-${item.seriesId}'),
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              key: ValueKey('open-favourite-${item.seriesId}'),
              borderRadius: BorderRadius.circular(9),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SeriesDetailsScreen(
                      seriesId: item.seriesId,
                      tmdbServiceFactory: tmdbServiceFactory,
                    ),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    _FavouritePoster(path: item.posterPath),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.titleLarge.copyWith(
                              fontSize: 17,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(item.year, style: AppTextStyles.bodyMedium),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(
                                Icons.star,
                                size: 15,
                                color: AppColors.ratingGold,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                item.rating?.toStringAsFixed(1) ?? 'N/A',
                                style: AppTextStyles.bodyMedium,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            key: ValueKey('remove-favourite-${item.seriesId}'),
            tooltip: 'Remove ${item.title} from favourites',
            onPressed: () => _confirmRemove(context),
            icon: const Icon(Icons.favorite, color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}

class _FavouritePoster extends StatelessWidget {
  const _FavouritePoster({required this.path});

  final String? path;

  @override
  Widget build(BuildContext context) {
    final posterUrl = path == null
        ? null
        : 'https://image.tmdb.org/t/p/w342$path';

    return ClipRRect(
      borderRadius: BorderRadius.circular(9),
      child: Container(
        width: 82,
        height: 118,
        color: AppColors.divider,
        child: posterUrl == null
            ? const Icon(
                Icons.live_tv_outlined,
                color: AppColors.secondaryText,
                size: 34,
              )
            : Image.network(
                posterUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.live_tv_outlined,
                  color: AppColors.secondaryText,
                  size: 34,
                ),
              ),
      ),
    );
  }
}
