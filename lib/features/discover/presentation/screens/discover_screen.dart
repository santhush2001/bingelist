import 'package:material_ui/material_ui.dart';

import '../../../../core/services/tmdb_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../series_details/presentation/screens/series_details_screen.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key, this.tmdbServiceFactory});

  final TMDBService Function()? tmdbServiceFactory;

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  late final TMDBService _tmdbService;
  final TextEditingController _searchController = TextEditingController();

  late Future<List<dynamic>> _seriesFuture;

  bool isSearching = false;

  @override
  void initState() {
    super.initState();
    _tmdbService = widget.tmdbServiceFactory?.call() ?? TMDBService();
    _seriesFuture = _tmdbService.getTrendingSeries();
  }

  void _searchSeries(String query) {
    if (query.trim().isEmpty) {
      setState(() {
        isSearching = false;
        _seriesFuture = _tmdbService.getTrendingSeries();
      });
      return;
    }

    setState(() {
      isSearching = true;
      _seriesFuture = _tmdbService.searchSeries(query.trim());
    });
  }

  void _clearSearch() {
    _searchController.clear();

    setState(() {
      isSearching = false;
      _seriesFuture = _tmdbService.getTrendingSeries();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tmdbService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Discover', style: AppTextStyles.displayLarge),
              const SizedBox(height: 6),
              const Text(
                'Find your next favourite series.',
                style: AppTextStyles.bodyMedium,
              ),
              const SizedBox(height: 24),

              // Search bar
              TextField(
                controller: _searchController,
                style: AppTextStyles.bodyLarge,
                textInputAction: TextInputAction.search,
                onSubmitted: _searchSeries,
                decoration: InputDecoration(
                  hintText: 'Search TV series...',
                  hintStyle: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 14,
                  ),
                  prefixIcon: const Icon(
                    Icons.search,
                    color: AppColors.secondaryText,
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _searchController.text.isEmpty
                          ? Icons.search
                          : Icons.close,
                    ),
                    onPressed: () {
                      if (_searchController.text.isEmpty) {
                        _searchSeries('');
                      } else {
                        _clearSearch();
                      }
                    },
                  ),
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),

              const SizedBox(height: 25),

              // Section heading
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isSearching ? 'Search Results' : 'Trending This Week',
                    style: AppTextStyles.titleLarge,
                  ),
                  IconButton(
                    tooltip: 'Refresh',
                    onPressed: () {
                      _searchSeries(_searchController.text);
                    },
                    icon: const Icon(
                      Icons.refresh,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Series list
              Expanded(
                child: FutureBuilder<List<dynamic>>(
                  future: _seriesFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      );
                    }

                    if (snapshot.hasError) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.error_outline,
                              size: 45,
                              color: AppColors.secondaryText,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Unable to load series.',
                              style: AppTextStyles.titleLarge,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${snapshot.error}',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.bodyMedium,
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: () {
                                _searchSeries(_searchController.text);
                              },
                              child: const Text('Try Again'),
                            ),
                          ],
                        ),
                      );
                    }

                    final series = snapshot.data ?? [];

                    if (series.isEmpty) {
                      return const Center(
                        child: Text(
                          'No series found.',
                          style: AppTextStyles.bodyMedium,
                        ),
                      );
                    }

                    return GridView.builder(
                      itemCount: series.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 20,
                            childAspectRatio: 0.62,
                          ),
                      itemBuilder: (context, index) {
                        final show = series[index];

                        return _DiscoverSeriesCard(
                          show: show,
                          tmdbServiceFactory: widget.tmdbServiceFactory,
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DiscoverSeriesCard extends StatelessWidget {
  final Map<String, dynamic> show;
  final TMDBService Function()? tmdbServiceFactory;

  const _DiscoverSeriesCard({
    required this.show,
    required this.tmdbServiceFactory,
  });

  @override
  Widget build(BuildContext context) {
    final posterPath = show['poster_path'];
    final posterUrl = posterPath != null
        ? 'https://image.tmdb.org/t/p/w500$posterPath'
        : null;

    final title = show['name'] ?? 'Unknown Series';
    final rating = show['vote_average'];
    final firstAirDate = show['first_air_date'] ?? '';

    final year = firstAirDate.toString().isNotEmpty
        ? firstAirDate.toString().substring(0, 4)
        : 'Unknown year';

    return GestureDetector(
      onTap: () {
        final seriesId = show['id'];
        if (seriesId is! int) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Series ID is unavailable.')),
          );
          return;
        }

        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => SeriesDetailsScreen(
              seriesId: seriesId,
              tmdbServiceFactory: tmdbServiceFactory,
            ),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: double.infinity,
                color: AppColors.surface,
                child: posterUrl != null
                    ? Image.network(
                        posterUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return const Center(
                            child: Icon(
                              Icons.tv,
                              size: 50,
                              color: AppColors.secondaryText,
                            ),
                          );
                        },
                      )
                    : const Center(
                        child: Icon(
                          Icons.tv,
                          size: 50,
                          color: AppColors.secondaryText,
                        ),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.titleLarge.copyWith(fontSize: 15),
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              const Icon(Icons.star, size: 14, color: AppColors.ratingGold),
              const SizedBox(width: 4),
              Text(
                rating != null ? (rating as num).toStringAsFixed(1) : 'N/A',
                style: AppTextStyles.bodyMedium,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  year,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMedium,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
