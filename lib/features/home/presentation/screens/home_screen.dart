import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/tmdb_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/review_sort.dart';
import '../../../../core/utils/series_sort.dart';
import '../../../main/presentation/screens/providers/watchlist_provider.dart';
import '../../../reviews/data/models/series_review.dart';
import '../../../reviews/data/repositories/series_reviews_repository.dart';
import '../../../series_details/presentation/screens/series_details_screen.dart';
import '../../../watchlist/presentation/screens/data/models/watchlist_item.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    this.tmdbServiceFactory,
    this.reviewsRepository,
    super.key,
  });

  final TMDBService Function()? tmdbServiceFactory;
  final SeriesReviewsDataSource? reviewsRepository;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final TMDBService _tmdbService;
  late final SeriesReviewsDataSource _reviewsRepository;
  late final Stream<List<SeriesReview>> _reviewsStream;
  late Future<List<dynamic>> _trendingFuture;

  @override
  void initState() {
    super.initState();
    _tmdbService = widget.tmdbServiceFactory?.call() ?? TMDBService();
    _reviewsRepository = widget.reviewsRepository ?? SeriesReviewsRepository();
    _reviewsStream = _reviewsRepository.watchReviews();
    _trendingFuture = _tmdbService.getTrendingSeries();
  }

  @override
  void dispose() {
    _tmdbService.dispose();
    super.dispose();
  }

  Future<void> _refreshHome() async {
    final trendingFuture = _tmdbService.getTrendingSeries();

    setState(() {
      _trendingFuture = trendingFuture;
    });

    try {
      await trendingFuture;
    } catch (error) {
      debugPrint('Could not refresh trending series: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Some home sections could not refresh.')),
      );
    }
  }

  void _openDetails(int seriesId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SeriesDetailsScreen(
          seriesId: seriesId,
          tmdbServiceFactory: widget.tmdbServiceFactory,
          reviewsRepository: _reviewsRepository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = context.watch<WatchlistProvider>().items;
    final recentlyAdded = sortSeriesItems(
      items,
      option: SeriesSortOption.recentlyAdded,
      addedAt: (item) => item.watchlistAddedAt,
    );
    final continueWatching =
        items
            .where(
              (item) =>
                  item.status == WatchStatus.watching ||
                  item.status == WatchStatus.onHold,
            )
            .toList()
          ..sort(
            (first, second) =>
                first.title.toLowerCase().compareTo(second.title.toLowerCase()),
          );

    return StreamBuilder<List<SeriesReview>>(
      stream: _reviewsStream,
      builder: (context, reviewSnapshot) {
        final reviews = reviewSnapshot.data ?? const <SeriesReview>[];
        final topRated = sortSeriesReviews(
          reviews,
          option: ReviewSortOption.highestRating,
        );
        final completedCount = items
            .where((item) => item.status == WatchStatus.completed)
            .length;
        final watchedEpisodeCount = items.fold<int>(
          0,
          (total, item) => total + item.watchedEpisodeCount,
        );
        final watchedMinutes = items.fold<int>(
          0,
          (total, item) =>
              total + item.watchedEpisodeCount * item.episodeRuntimeMinutes,
        );

        return Scaffold(
          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: _refreshHome,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.live_tv_rounded,
                          color: AppColors.primary,
                          size: 30,
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'BingeList',
                            style: TextStyle(
                              color: AppColors.primaryText,
                              fontSize: 27,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Welcome back!',
                      style: AppTextStyles.headlineLarge,
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Pick up where you left off or find something new.',
                      style: AppTextStyles.bodyMedium,
                    ),
                    const SizedBox(height: 24),
                    const _SectionTitle(title: 'Your Activity'),
                    const SizedBox(height: 12),
                    GridView.count(
                      crossAxisCount: 2,
                      childAspectRatio: 2.15,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        _ActivityStat(
                          icon: Icons.bookmark_outline,
                          value: '${items.length}',
                          label: 'In Watchlist',
                        ),
                        _ActivityStat(
                          icon: Icons.check_circle_outline,
                          value: '$completedCount',
                          label: 'Completed',
                        ),
                        _ActivityStat(
                          icon: Icons.playlist_play,
                          value: '$watchedEpisodeCount',
                          label: 'Episodes Watched',
                        ),
                        _ActivityStat(
                          key: const ValueKey('home-stat-watch-time'),
                          icon: Icons.schedule_outlined,
                          value: _formatWatchTime(watchedMinutes),
                          label: 'Time Spent',
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Estimated from episodes watched and average episode runtime.',
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 28),
                    _SectionTitle(title: 'Continue Watching'),
                    const SizedBox(height: 12),
                    if (continueWatching.isEmpty)
                      const _EmptySection(
                        message: 'Series you mark as Watching or On Hold will show up here.',
                      )
                    else
                      _SeriesStrip(
                        items: [
                          for (final item in continueWatching)
                            _HomeSeries(
                              seriesId: item.seriesId,
                              title: item.title,
                              posterPath: item.posterPath,
                              caption: item.status == WatchStatus.onHold
                                  ? item.totalEpisodes > 0
                                        ? 'On hold · ${item.watchedEpisodeCount}/'
                                              '${item.totalEpisodes} episodes'
                                        : 'On hold'
                                  : item.totalEpisodes > 0
                                  ? '${item.watchedEpisodeCount}/'
                                        '${item.totalEpisodes} episodes watched'
                                  : 'Continue watching',
                              progress: item.progress,
                            ),
                        ],
                        onTap: _openDetails,
                      ),
                    const SizedBox(height: 28),
                    const _SectionTitle(title: 'Trending Series'),
                    const SizedBox(height: 12),
                    _RemoteSeriesStrip(
                      future: _trendingFuture,
                      emptyMessage:
                          'No trending series are available right now.',
                      loadingMessage: 'Loading trending series...',
                      onTap: _openDetails,
                      caption: 'Trending this week',
                    ),
                    const SizedBox(height: 28),
                    const _SectionTitle(title: 'Recently Added'),
                    const SizedBox(height: 12),
                    if (recentlyAdded.isEmpty)
                      const _EmptySection(
                        message: 'Series you add to your Watchlist will appear here.',
                      )
                    else
                      _SeriesStrip(
                        items: [
                          for (final item in recentlyAdded.take(10))
                            _HomeSeries(
                              seriesId: item.seriesId,
                              title: item.title,
                              posterPath: item.posterPath,
                              caption: _addedLabel(item.watchlistAddedAt),
                              rating: item.rating,
                            ),
                        ],
                        onTap: _openDetails,
                      ),
                    const SizedBox(height: 28),
                    _SectionTitle(title: 'Top Rated by You'),
                    const SizedBox(height: 12),
                    if (reviewSnapshot.hasError)
                      const _EmptySection(
                        message: 'Could not load your ratings right now.',
                      )
                    else if (!reviewSnapshot.hasData)
                      const _EmptySection(message: 'Loading your ratings...')
                    else if (topRated.isEmpty)
                      const _EmptySection(
                        message: 'Rate a series to see your top picks here.',
                      )
                    else
                      _SeriesStrip(
                        items: [
                          for (final review in topRated.take(10))
                            _HomeSeries(
                              seriesId: review.seriesId,
                              title: review.title,
                              posterPath: review.posterPath,
                              caption: review.year,
                              rating: review.personalRating,
                            ),
                        ],
                        onTap: _openDetails,
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

List<SeriesReview> sortSeriesReviewsByPersonalRating(
  Iterable<SeriesReview> reviews,
) {
  final sorted = List<SeriesReview>.of(reviews)
    ..sort((first, second) {
      final ratingComparison = second.personalRating.compareTo(
        first.personalRating,
      );
      if (ratingComparison != 0) return ratingComparison;
      return first.seriesId.compareTo(second.seriesId);
    });
  return sorted;
}

String _addedLabel(DateTime? date) {
  if (date == null) return 'In your Watchlist';
  final now = DateTime.now();
  final localDate = date.toLocal();
  final today = DateTime(now.year, now.month, now.day);
  final addedDay = DateTime(localDate.year, localDate.month, localDate.day);
  final daysAgo = today.difference(addedDay).inDays;
  if (daysAgo == 0) return 'Added today';
  if (daysAgo == 1) return 'Added yesterday';
  return 'Added ${localDate.month}/${localDate.day}/${localDate.year}';
}

String _formatWatchTime(int totalMinutes) {
  if (totalMinutes <= 0) return '0m';

  final totalHours = totalMinutes ~/ 60;
  if (totalHours < 24) {
    final minutes = totalMinutes % 60;
    if (totalHours == 0) return '${minutes}m';
    return minutes == 0 ? '${totalHours}h' : '${totalHours}h ${minutes}m';
  }

  final totalDays = totalHours ~/ 24;
  final years = totalDays ~/ 365;
  final days = totalDays % 365;
  if (years > 0) {
    return '${years}y ${days}d ${totalHours % 24}h';
  }
  return '${totalDays}d ${totalHours % 24}h';
}

class _HomeSeries {
  const _HomeSeries({
    required this.seriesId,
    required this.title,
    required this.posterPath,
    this.caption,
    this.rating,
    this.progress,
  });

  final int seriesId;
  final String title;
  final String? posterPath;
  final String? caption;
  final double? rating;
  final double? progress;
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(title, style: AppTextStyles.titleLarge);
  }
}

class _ActivityStat extends StatelessWidget {
  const _ActivityStat({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.primaryText,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptySection extends StatelessWidget {
  const _EmptySection({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: AppTextStyles.bodyMedium,
      ),
    );
  }
}

class _SeriesStrip extends StatelessWidget {
  const _SeriesStrip({required this.items, required this.onTap});

  final List<_HomeSeries> items;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 245,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          return _SeriesPosterCard(
            item: item,
            onTap: () => onTap(item.seriesId),
          );
        },
      ),
    );
  }
}

class _RemoteSeriesStrip extends StatelessWidget {
  const _RemoteSeriesStrip({
    required this.future,
    required this.emptyMessage,
    required this.loadingMessage,
    required this.caption,
    required this.onTap,
  });

  final Future<List<dynamic>> future;
  final String emptyMessage;
  final String loadingMessage;
  final String caption;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const _EmptySection(
            message: 'Could not load trending series right now.',
          );
        }
        if (!snapshot.hasData) {
          return _EmptySection(message: loadingMessage);
        }

        final items = <_HomeSeries>[];
        for (final result in snapshot.data!) {
          if (result is! Map<String, dynamic>) continue;
          final id = result['id'];
          if (id is! num) continue;
          items.add(
            _HomeSeries(
              seriesId: id.toInt(),
              title: result['name'] as String? ?? 'Unknown Series',
              posterPath: result['poster_path'] as String?,
              caption: caption,
              rating: (result['vote_average'] as num?)?.toDouble(),
            ),
          );
        }

        if (items.isEmpty) return _EmptySection(message: emptyMessage);
        return _SeriesStrip(items: items.take(10).toList(), onTap: onTap);
      },
    );
  }
}

class _SeriesPosterCard extends StatelessWidget {
  const _SeriesPosterCard({required this.item, required this.onTap});

  final _HomeSeries item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final posterUrl = item.posterPath == null
        ? null
        : 'https://image.tmdb.org/t/p/w342${item.posterPath}';

    return SizedBox(
      width: 142,
      child: Card(
        key: ValueKey('home-series-${item.seriesId}'),
        color: AppColors.surface,
        margin: const EdgeInsets.only(right: 12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SizedBox(
                  width: double.infinity,
                  child: posterUrl == null
                      ? const ColoredBox(
                          color: AppColors.divider,
                          child: Icon(
                            Icons.live_tv_outlined,
                            size: 40,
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
                              size: 40,
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.primaryText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (item.caption != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        item.caption!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyMedium,
                      ),
                    ],
                    if (item.rating != null) ...[
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          const Icon(
                            Icons.star,
                            size: 14,
                            color: AppColors.ratingGold,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            item.rating!.toStringAsFixed(1),
                            style: AppTextStyles.bodyMedium,
                          ),
                        ],
                      ),
                    ],
                    if (item.progress != null) ...[
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: item.progress,
                        backgroundColor: AppColors.divider,
                        color: AppColors.primary,
                        minHeight: 4,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
