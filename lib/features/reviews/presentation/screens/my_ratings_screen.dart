import 'package:material_ui/material_ui.dart';

import 'package:bingelist/core/services/tmdb_service.dart';
import 'package:bingelist/core/theme/app_colors.dart';
import 'package:bingelist/core/theme/app_text_styles.dart';
import 'package:bingelist/core/utils/review_sort.dart';
import 'package:bingelist/features/reviews/data/models/series_review.dart';
import 'package:bingelist/features/reviews/data/repositories/series_reviews_repository.dart';
import 'package:bingelist/features/series_details/presentation/screens/series_details_screen.dart';

class MyRatingsScreen extends StatefulWidget {
  const MyRatingsScreen({
    this.reviewsRepository,
    this.tmdbServiceFactory,
    super.key,
  });

  final SeriesReviewsDataSource? reviewsRepository;
  final TMDBService Function()? tmdbServiceFactory;

  @override
  State<MyRatingsScreen> createState() => _MyRatingsScreenState();
}

class _MyRatingsScreenState extends State<MyRatingsScreen> {
  late final SeriesReviewsDataSource _reviewsRepository =
      widget.reviewsRepository ?? SeriesReviewsRepository();
  late final Stream<List<SeriesReview>> _reviewsStream = _reviewsRepository
      .watchReviews();

  ReviewSortOption _sortOption = ReviewSortOption.recentlyRated;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Ratings')),
      body: StreamBuilder<List<SeriesReview>>(
        stream: _reviewsStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Could not load your ratings.'));
          }
          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          final reviews = sortSeriesReviews(
            snapshot.data!,
            option: _sortOption,
          );
          if (reviews.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'You have not rated any series yet. Rate a series from its details.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMedium,
                ),
              ),
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Row(
                  children: [
                    Text('${reviews.length} rated series'),
                    const Spacer(),
                    Text('Sort by', style: AppTextStyles.bodyMedium),
                    const SizedBox(width: 8),
                    DropdownButtonHideUnderline(
                      child: DropdownButton<ReviewSortOption>(
                        key: const ValueKey('review-sort-dropdown'),
                        value: _sortOption,
                        items: [
                          for (final option in ReviewSortOption.values)
                            DropdownMenuItem(
                              value: option,
                              child: Text(option.label),
                            ),
                        ],
                        onChanged: (option) {
                          if (option == null) return;
                          setState(() => _sortOption = option);
                        },
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  itemCount: reviews.length,
                  itemBuilder: (context, index) {
                    final review = reviews[index];
                    return _RatedSeriesCard(
                      review: review,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => SeriesDetailsScreen(
                              seriesId: review.seriesId,
                              tmdbServiceFactory: widget.tmdbServiceFactory,
                              reviewsRepository: _reviewsRepository,
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RatedSeriesCard extends StatelessWidget {
  const _RatedSeriesCard({required this.review, required this.onTap});

  final SeriesReview review;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final posterUrl = review.posterPath == null
        ? null
        : 'https://image.tmdb.org/t/p/w342${review.posterPath}';

    return Card(
      key: ValueKey('rated-series-${review.seriesId}'),
      color: AppColors.surface,
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        key: ValueKey('open-rated-series-${review.seriesId}'),
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: SizedBox(
                  width: 72,
                  height: 104,
                  child: posterUrl == null
                      ? const ColoredBox(
                          color: AppColors.divider,
                          child: Icon(
                            Icons.live_tv_outlined,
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
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.titleLarge.copyWith(fontSize: 17),
                    ),
                    const SizedBox(height: 8),
                    Text(review.year, style: AppTextStyles.bodyMedium),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.star,
                          size: 17,
                          color: AppColors.ratingGold,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${review.personalRating.toStringAsFixed(1)}/10',
                          style: AppTextStyles.bodyMedium,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.secondaryText),
            ],
          ),
        ),
      ),
    );
  }
}
