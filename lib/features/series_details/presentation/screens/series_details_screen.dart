import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/series_release_info.dart';
import '../../../../core/services/tmdb_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/series_genres.dart';
import '../../../../core/utils/series_runtime.dart';
import '../../../main/presentation/screens/providers/watchlist_provider.dart';
import '../../../reviews/data/models/series_review.dart';
import '../../../reviews/data/repositories/series_reviews_repository.dart';
import '../../../watchlist/presentation/screens/data/models/watchlist_item.dart';

class SeriesDetailsScreen extends StatefulWidget {
  const SeriesDetailsScreen({
    required this.seriesId,
    this.tmdbServiceFactory,
    this.reviewsRepository,
    super.key,
  });

  final int seriesId;
  final TMDBService Function()? tmdbServiceFactory;
  final SeriesReviewsDataSource? reviewsRepository;

  @override
  State<SeriesDetailsScreen> createState() => _SeriesDetailsScreenState();
}

class _SeriesDetailsScreenState extends State<SeriesDetailsScreen> {
  late final TMDBService _tmdbService;
  late final SeriesReviewsDataSource _reviewsRepository;
  late final Future<Map<String, dynamic>> _seriesFuture;
  StreamSubscription<SeriesReview?>? _reviewSubscription;
  final TextEditingController _reviewController = TextEditingController();

  double _personalRating = 8.0;
  SeriesReview? _savedReview;
  Object? _reviewLoadError;
  bool _reviewLoaded = false;
  bool _isSavingReview = false;
  bool _isDeletingReview = false;

  @override
  void initState() {
    super.initState();
    _tmdbService = widget.tmdbServiceFactory?.call() ?? TMDBService();
    _reviewsRepository = widget.reviewsRepository ?? SeriesReviewsRepository();
    _listenForReview();
    _seriesFuture = _tmdbService.getSeriesDetails(widget.seriesId).then((
      series,
    ) {
      if (mounted) {
        final releaseInfo = SeriesReleaseInfo.fromDetails(series);
        context.read<WatchlistProvider>().updateSeriesProgress(
          widget.seriesId,
          releasedEpisodeCount: releaseInfo.releasedEpisodeCount,
          isEnded: releaseInfo.isEnded,
          hasUpcomingEpisodes: releaseInfo.hasUpcomingEpisodes,
          releasedEpisodesBySeason: releaseInfo.hasReleasedEpisodeData
              ? releaseInfo.releasedEpisodesBySeason
              : null,
          genres: readSeriesGenres(series['genres']),
          episodeRuntimeMinutes: readAverageEpisodeRuntimeMinutes(
            series['episode_run_time'],
          ),
        );
      }
      return series;
    });
  }

  @override
  void dispose() {
    unawaited(_reviewSubscription?.cancel());
    _reviewController.dispose();
    _tmdbService.dispose();
    super.dispose();
  }

  void _listenForReview() {
    try {
      _reviewSubscription = _reviewsRepository
          .watchReview(widget.seriesId)
          .listen(
            (review) {
              if (!mounted) return;
              setState(() {
                _savedReview = review;
                _personalRating = review?.personalRating ?? 8.0;
                _reviewController.text = review?.review ?? '';
                _reviewLoaded = true;
                _reviewLoadError = null;
              });
            },
            onError: (Object error, StackTrace stackTrace) {
              debugPrint('Could not load series review: $error');
              if (!mounted) return;
              setState(() {
                _reviewLoadError = error;
                _reviewLoaded = true;
              });
            },
          );
    } catch (error) {
      debugPrint('Could not load series review: $error');
      _reviewLoadError = error;
      _reviewLoaded = true;
    }
  }

  Future<void> _saveReview({
    required String title,
    required String? posterPath,
    required String year,
  }) async {
    setState(() => _isSavingReview = true);
    try {
      await _reviewsRepository.saveReview(
        SeriesReview(
          seriesId: widget.seriesId,
          title: title,
          posterPath: posterPath,
          year: year,
          personalRating: _personalRating,
          review: _reviewController.text.trim(),
          createdAt: _savedReview?.createdAt,
          updatedAt: DateTime.now(),
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your rating and review were saved.')),
      );
    } catch (error) {
      debugPrint('Could not save series review: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save your rating. Try again.')),
      );
    } finally {
      if (mounted) setState(() => _isSavingReview = false);
    }
  }

  Future<void> _deleteReview() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete rating?'),
        content: const Text('This will delete your rating and review.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isDeletingReview = true);
    try {
      await _reviewsRepository.deleteReview(widget.seriesId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your rating and review were deleted.')),
      );
    } catch (error) {
      debugPrint('Could not delete series review: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not delete your rating. Try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isDeletingReview = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<Map<String, dynamic>>(
        future: _seriesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          if (snapshot.hasError) {
            return _LoadError(
              message: '${snapshot.error}',
              onRetry: () {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) => SeriesDetailsScreen(
                      seriesId: widget.seriesId,
                      tmdbServiceFactory: widget.tmdbServiceFactory,
                      reviewsRepository: widget.reviewsRepository,
                    ),
                  ),
                );
              },
            );
          }

          final series = snapshot.data;
          if (series == null) {
            return const Center(child: Text('Series details are unavailable.'));
          }

          return _buildDetails(series);
        },
      ),
    );
  }

  Widget _buildDetails(Map<String, dynamic> series) {
    final title = series['name'] as String? ?? 'Unknown Series';
    final overview = series['overview'] as String? ?? '';
    final posterPath = series['poster_path'] as String?;
    final backdropPath = series['backdrop_path'] as String?;
    final firstAirDate = series['first_air_date'] as String? ?? '';
    final year = firstAirDate.length >= 4 ? firstAirDate.substring(0, 4) : '—';
    final voteAverage = series['vote_average'];
    final rating = voteAverage is num ? voteAverage.toStringAsFixed(1) : 'N/A';
    final watchlistProvider = context.watch<WatchlistProvider>();
    final isInWatchlist = watchlistProvider.isInWatchlist(widget.seriesId);
    final isFavourite = watchlistProvider.isFavourite(widget.seriesId);
    final seasons = _readSeasons(series['seasons']);
    final releaseInfo = SeriesReleaseInfo.fromDetails(series);
    final releasedEpisodeCount = releaseInfo.releasedEpisodeCount;
    final isEnded = releaseInfo.isEnded;
    final seriesGenres = readSeriesGenres(series['genres']);
    final genres = seriesGenres.join(', ');

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 300,
          pinned: true,
          backgroundColor: AppColors.background,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
          flexibleSpace: FlexibleSpaceBar(
            background: Stack(
              fit: StackFit.expand,
              children: [
                if (backdropPath != null)
                  Image.network(
                    'https://image.tmdb.org/t/p/w1280$backdropPath',
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _backdropFallback(),
                  )
                else
                  _backdropFallback(),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, AppColors.background],
                    ),
                  ),
                ),
                Positioned(
                  bottom: 20,
                  left: 20,
                  right: 20,
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 35),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Poster(path: posterPath),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.star,
                                color: AppColors.ratingGold,
                                size: 20,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                '$rating/10',
                                style: const TextStyle(
                                  color: AppColors.primaryText,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '$year  •  ${seasons.length} '
                            '${seasons.length == 1 ? 'Season' : 'Seasons'}',
                            style: AppTextStyles.bodyMedium,
                          ),
                          if (genres.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(genres, style: AppTextStyles.bodyMedium),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          final watchlist = context.read<WatchlistProvider>();
                          if (isInWatchlist) {
                            watchlist.removeFromWatchlist(widget.seriesId);
                          } else {
                            watchlist.addToWatchlist(
                              WatchlistItem(
                                seriesId: widget.seriesId,
                                title: title,
                                posterPath: posterPath,
                                year: year,
                                rating: voteAverage is num
                                    ? voteAverage.toDouble()
                                    : null,
                                genres: seriesGenres,
                                episodeRuntimeMinutes:
                                    readAverageEpisodeRuntimeMinutes(
                                      series['episode_run_time'],
                                    ),
                                totalEpisodes: releasedEpisodeCount ?? 0,
                                isEnded: isEnded,
                              ),
                            );
                            watchlist.updateSeriesProgress(
                              widget.seriesId,
                              releasedEpisodeCount: releasedEpisodeCount,
                              isEnded: isEnded,
                              hasUpcomingEpisodes:
                                  releaseInfo.hasUpcomingEpisodes,
                              releasedEpisodesBySeason:
                                  releaseInfo.releasedEpisodesBySeason,
                            );
                          }
                        },
                        icon: Icon(isInWatchlist ? Icons.check : Icons.add),
                        label: Text(
                          isInWatchlist ? 'In Watchlist' : 'Add to Watchlist',
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    IconButton(
                      key: ValueKey('toggle-favourite-${widget.seriesId}'),
                      tooltip: isFavourite
                          ? 'Remove $title from favourites'
                          : 'Add $title to favourites',
                      onPressed: () {
                        context.read<WatchlistProvider>().toggleFavourite(
                          WatchlistItem(
                            seriesId: widget.seriesId,
                            title: title,
                            posterPath: posterPath,
                            year: year,
                            rating: voteAverage is num
                                ? voteAverage.toDouble()
                                : null,
                            genres: seriesGenres,
                            episodeRuntimeMinutes:
                                readAverageEpisodeRuntimeMinutes(
                                  series['episode_run_time'],
                                ),
                            totalEpisodes: releasedEpisodeCount ?? 0,
                            isEnded: isEnded,
                          ),
                        );
                      },
                      icon: Icon(
                        isFavourite ? Icons.favorite : Icons.favorite_border,
                        color: isFavourite
                            ? AppColors.primary
                            : AppColors.primaryText,
                        size: 28,
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.surface,
                        padding: const EdgeInsets.all(13),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 30),
                const Text('Overview', style: AppTextStyles.titleLarge),
                const SizedBox(height: 12),
                Text(
                  overview.isEmpty ? 'No overview is available.' : overview,
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 14,
                    height: 1.7,
                  ),
                ),
                const SizedBox(height: 30),
                _buildReviewEditor(
                  title: title,
                  posterPath: posterPath,
                  year: year,
                ),
                const SizedBox(height: 30),
                _SeasonEpisodeSection(
                  seriesId: widget.seriesId,
                  seasons: seasons,
                  tmdbService: _tmdbService,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReviewEditor({
    required String title,
    required String? posterPath,
    required String year,
  }) {
    if (!_reviewLoaded) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (_reviewLoadError != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Could not load your rating and review.'),
          TextButton(
            onPressed: () {
              setState(() {
                _reviewLoaded = false;
                _reviewLoadError = null;
              });
              unawaited(_reviewSubscription?.cancel());
              _listenForReview();
            },
            child: const Text('Try again'),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Your Rating', style: AppTextStyles.titleLarge),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Rate this series',
                    style: AppTextStyles.bodyLarge,
                  ),
                  Text(
                    '${_personalRating.toStringAsFixed(1)}/10',
                    style: const TextStyle(
                      color: AppColors.ratingGold,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
              Slider(
                key: const ValueKey('personal-rating-slider'),
                value: _personalRating,
                min: 0,
                max: 10,
                divisions: 100,
                activeColor: AppColors.primary,
                onChanged: _isSavingReview
                    ? null
                    : (value) => setState(() => _personalRating = value),
              ),
              const SizedBox(height: 12),
              const Text('Your Review', style: AppTextStyles.titleLarge),
              const SizedBox(height: 8),
              TextField(
                key: const ValueKey('series-review-input'),
                controller: _reviewController,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(
                  hintText: 'Write an optional review...',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                key: const ValueKey('save-series-review'),
                onPressed: _isSavingReview || _isDeletingReview
                    ? null
                    : () => _saveReview(
                        title: title,
                        posterPath: posterPath,
                        year: year,
                      ),
                icon: _isSavingReview
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  _savedReview == null ? 'Save Rating' : 'Update Rating',
                ),
              ),
              if (_savedReview != null) ...[
                const SizedBox(height: 4),
                TextButton.icon(
                  key: const ValueKey('delete-series-review'),
                  onPressed: _isSavingReview || _isDeletingReview
                      ? null
                      : _deleteReview,
                  icon: const Icon(Icons.delete_outline),
                  label: Text(
                    _isDeletingReview ? 'Deleting...' : 'Delete Rating',
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  List<Map<String, dynamic>> _readSeasons(Object? value) {
    if (value is! List) {
      return [];
    }

    return value
        .whereType<Map<String, dynamic>>()
        .where((season) => season['season_number'] is int)
        .toList();
  }
}

class _SeasonEpisodeSection extends StatefulWidget {
  const _SeasonEpisodeSection({
    required this.seriesId,
    required this.seasons,
    required this.tmdbService,
  });

  final int seriesId;
  final List<Map<String, dynamic>> seasons;
  final TMDBService tmdbService;

  @override
  State<_SeasonEpisodeSection> createState() => _SeasonEpisodeSectionState();
}

class _SeasonEpisodeSectionState extends State<_SeasonEpisodeSection> {
  int? _selectedSeasonNumber;
  Future<Map<String, dynamic>>? _seasonFuture;

  @override
  void initState() {
    super.initState();
    if (widget.seasons.isNotEmpty) {
      final firstSeason = widget.seasons.firstWhere(
        (season) => season['season_number'] != 0,
        orElse: () => widget.seasons.first,
      );
      _loadSeason(firstSeason['season_number'] as int);
    }
  }

  void _loadSeason(int seasonNumber) {
    setState(() {
      _selectedSeasonNumber = seasonNumber;
      _seasonFuture = widget.tmdbService.getSeasonDetails(
        widget.seriesId,
        seasonNumber,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final watchlistItem = context.watch<WatchlistProvider>().itemForSeries(
      widget.seriesId,
    );
    final canTrackEpisodes = watchlistItem != null;

    if (widget.seasons.isEmpty) {
      return const Text(
        'No seasons are available.',
        style: AppTextStyles.bodyMedium,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Episodes', style: AppTextStyles.titleLarge),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: _selectedSeasonNumber,
              isExpanded: true,
              dropdownColor: AppColors.surface,
              items: widget.seasons.map((season) {
                final number = season['season_number'] as int;
                final name = season['name'] as String? ?? 'Season $number';
                return DropdownMenuItem<int>(value: number, child: Text(name));
              }).toList(),
              onChanged: (number) {
                if (number != null) {
                  _loadSeason(number);
                }
              },
            ),
          ),
        ),
        const SizedBox(height: 14),
        FutureBuilder<Map<String, dynamic>>(
          future: _seasonFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              );
            }

            if (snapshot.hasError) {
              return Text(
                'Unable to load episodes: ${snapshot.error}',
                style: AppTextStyles.bodyMedium,
              );
            }

            final episodes = snapshot.data?['episodes'];
            if (episodes is! List || episodes.isEmpty) {
              return const Text(
                'No episodes are available for this season.',
                style: AppTextStyles.bodyMedium,
              );
            }

            final seasonNumber = _selectedSeasonNumber!;
            final seasonEpisodes = episodes
                .whereType<Map<String, dynamic>>()
                .toList();
            final episodeNumbers = seasonEpisodes
                .map((episode) => episode['episode_number'])
                .whereType<int>()
                .toList();
            final isSeasonWatched =
                watchlistItem != null &&
                canTrackEpisodes &&
                episodeNumbers.isNotEmpty &&
                episodeNumbers.every(
                  (number) =>
                      watchlistItem.isEpisodeWatched(seasonNumber, number),
                );

            return Column(
              children: [
                if (canTrackEpisodes)
                  CheckboxListTile(
                    key: ValueKey('season-checkbox-$seasonNumber'),
                    contentPadding: EdgeInsets.zero,
                    title: Text('Season $seasonNumber watched'),
                    value: isSeasonWatched,
                    onChanged: (watched) {
                      if (watched == null) return;
                      context.read<WatchlistProvider>().setSeasonWatched(
                        widget.seriesId,
                        seasonNumber,
                        episodeNumbers,
                        watched,
                      );
                    },
                  ),
                ...seasonEpisodes.map(
                  (episode) => _episodeCard(episode, seasonNumber),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _episodeCard(Map<String, dynamic> episode, int seasonNumber) {
    final number = episode['episode_number'] ?? '?';
    final title = episode['name'] as String? ?? 'Untitled episode';
    final runtime = episode['runtime'];
    final episodeNumber = episode['episode_number'];
    final watchlist = context.watch<WatchlistProvider>();
    final watchlistItem = watchlist.itemForSeries(widget.seriesId);
    final isWatched =
        watchlistItem != null &&
        episodeNumber is int &&
        watchlistItem.isEpisodeWatched(seasonNumber, episodeNumber);
    final airDate = episode['air_date'] as String?;
    final detail = runtime is num
        ? '$runtime min'
        : (airDate?.isNotEmpty ?? false)
        ? airDate!
        : 'Runtime unavailable';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(
                '$number',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyLarge.copyWith(
                    fontWeight: FontWeight.w600,
                    decoration: isWatched
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                  ),
                ),
                const SizedBox(height: 5),
                Text(detail, style: AppTextStyles.bodyMedium),
              ],
            ),
          ),
          if (episodeNumber is int && watchlistItem != null)
            Checkbox(
              key: ValueKey('episode-checkbox-$seasonNumber-$episodeNumber'),
              value: isWatched,
              onChanged: (_) {
                context.read<WatchlistProvider>().toggleEpisode(
                  widget.seriesId,
                  seasonNumber,
                  episodeNumber,
                );
              },
            ),
        ],
      ),
    );
  }
}

class _Poster extends StatelessWidget {
  const _Poster({required this.path});

  final String? path;

  @override
  Widget build(BuildContext context) {
    if (path == null) {
      return const SizedBox(
        width: 105,
        height: 155,
        child: Center(
          child: Icon(Icons.tv, size: 45, color: AppColors.secondaryText),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.network(
        'https://image.tmdb.org/t/p/w342$path',
        width: 105,
        height: 155,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const SizedBox(
          width: 105,
          height: 155,
          child: Center(
            child: Icon(Icons.tv, size: 45, color: AppColors.secondaryText),
          ),
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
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
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium,
            ),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: onRetry, child: const Text('Try Again')),
          ],
        ),
      ),
    );
  }
}

Widget _backdropFallback() {
  return const DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppColors.surface, AppColors.background],
      ),
    ),
  );
}
