import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/utils/series_sort.dart';
import '../../../../core/widgets/series_sort_dropdown.dart';
import '../../../../core/services/tmdb_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../main/presentation/screens/providers/watchlist_provider.dart';
import '../../../series_details/presentation/screens/series_details_screen.dart';
import 'data/models/watchlist_item.dart';

class WatchlistScreen extends StatefulWidget {
  const WatchlistScreen({this.tmdbServiceFactory, super.key});

  final TMDBService Function()? tmdbServiceFactory;

  @override
  State<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends State<WatchlistScreen> {
  static const List<WatchStatus> _statuses = WatchStatus.values;

  WatchStatus? _selectedStatus;
  SeriesSortOption _sortOption = SeriesSortOption.recentlyAdded;

  Future<void> _refreshWatchlist() async {
    try {
      final failedCount = await context
          .read<WatchlistProvider>()
          .syncSeriesReleases(force: true);
      if (failedCount > 0 && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Could not check updates for $failedCount series. Try again.',
            ),
          ),
        );
      }
    } catch (error) {
      debugPrint('Watchlist refresh failed: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not refresh your Watchlist.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final watchlist = context.watch<WatchlistProvider>();
    final items = watchlist.items;
    final filteredItems = sortSeriesItems(
      _selectedStatus == null
          ? items
          : items.where((item) => item.status == _selectedStatus),
      option: _sortOption,
      addedAt: (item) => item.watchlistAddedAt,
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
                  const Text('Watchlist', style: AppTextStyles.displayLarge),
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.bookmark,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${items.length}',
                              style: AppTextStyles.headlineLarge,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'series in your collection',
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
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  for (final status in <WatchStatus?>[null, ..._statuses])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        key: ValueKey(
                          'filter-${status == null ? 'All' : _statusLabel(status)}',
                        ),
                        label: Text(
                          status == null ? 'All' : _statusLabel(status),
                        ),
                        selected: _selectedStatus == status,
                        onSelected: (_) {
                          setState(() {
                            _selectedStatus = status;
                          });
                        },
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.surface,
                        labelStyle: TextStyle(
                          color: AppColors.primaryText,
                          fontSize: 12,
                          fontWeight: _selectedStatus == status
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                        side: BorderSide.none,
                        showCheckmark: false,
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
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
            const SizedBox(height: 8),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refreshWatchlist,
                child: filteredItems.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          SizedBox(
                            height: MediaQuery.sizeOf(context).height * 0.45,
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.movie_filter_outlined,
                                    size: 44,
                                    color: AppColors.secondaryText,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    items.isEmpty
                                        ? 'Your watchlist is empty. Add a series from its details.'
                                        : 'No series in ${_statusLabel(_selectedStatus!)} yet.',
                                    textAlign: TextAlign.center,
                                    style: AppTextStyles.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      )
                    : ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                        itemCount: filteredItems.length,
                        itemBuilder: (context, index) {
                          final item = filteredItems[index];
                          return _WatchlistCard(
                            item: item,
                            tmdbServiceFactory: widget.tmdbServiceFactory,
                            onStatusChanged: (status) {
                              context.read<WatchlistProvider>().updateStatus(
                                item.seriesId,
                                status,
                              );
                            },
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WatchlistCard extends StatelessWidget {
  const _WatchlistCard({
    required this.item,
    required this.onStatusChanged,
    required this.tmdbServiceFactory,
  });

  final WatchlistItem item;
  final ValueChanged<WatchStatus> onStatusChanged;
  final TMDBService Function()? tmdbServiceFactory;

  @override
  Widget build(BuildContext context) {
    final isCompleted = item.status == WatchStatus.completed;
    final isCaughtUp = !isCompleted && item.isCaughtUp;
    final progress = isCompleted ? 1.0 : item.progress;
    final progressLabel = isCompleted
        ? 'Series completed'
        : isCaughtUp
        ? 'Caught up'
        : item.totalEpisodes > 0
        ? '${item.watchedEpisodeCount}/${item.totalEpisodes} episodes watched'
        : item.watchedEpisodeCount == 0
        ? 'Episode progress not tracked yet'
        : '${item.watchedEpisodeCount} episodes watched';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            key: ValueKey('open-watchlist-poster-${item.seriesId}'),
            borderRadius: BorderRadius.circular(9),
            onTap: () => _openDetails(context),
            child: _SeriesPoster(path: item.posterPath),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: InkWell(
                        key: ValueKey('open-watchlist-title-${item.seriesId}'),
                        onTap: () => _openDetails(context),
                        child: Text(
                          item.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.titleLarge.copyWith(
                            fontSize: 17,
                          ),
                        ),
                      ),
                    ),
                    PopupMenuButton<WatchStatus>(
                      tooltip: 'Change status for ${item.title}',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 180),
                      icon: const Icon(
                        Icons.more_vert,
                        color: AppColors.secondaryText,
                      ),
                      onSelected: onStatusChanged,
                      itemBuilder: (context) => [
                        for (final status in WatchStatus.values)
                          PopupMenuItem(
                            key: ValueKey(
                              'status-option-${_statusLabel(status)}',
                            ),
                            value: status,
                            child: Row(
                              children: [
                                if (item.status == status) ...[
                                  const Icon(
                                    Icons.check,
                                    size: 18,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                Text(_statusLabel(status)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 3),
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
                    const SizedBox(width: 9),
                    Text('·', style: AppTextStyles.bodyMedium),
                    const SizedBox(width: 9),
                    Text(item.year, style: AppTextStyles.bodyMedium),
                  ],
                ),
                if (item.genres.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final genre in item.genres)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            genre,
                            style: const TextStyle(
                              color: AppColors.primaryText,
                              fontSize: 11,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 9),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _statusColor(item.status).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _statusLabel(item.status),
                    style: TextStyle(
                      color: _statusColor(item.status),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        progressLabel,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyMedium,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${(progress * 100).round()}%',
                      style: AppTextStyles.bodyMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  key: ValueKey('progress-indicator-${item.seriesId}'),
                  value: progress,
                  backgroundColor: AppColors.divider,
                  color: isCompleted
                      ? _statusColor(WatchStatus.completed)
                      : isCaughtUp
                      ? _statusColor(WatchStatus.planToWatch)
                      : AppColors.primary,
                  minHeight: 5,
                  borderRadius: BorderRadius.circular(5),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    key: ValueKey('track-episodes-${item.seriesId}'),
                    onPressed: () {
                      _openDetails(context);
                    },
                    icon: const Icon(Icons.checklist),
                    label: const Text('Track episodes'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openDetails(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SeriesDetailsScreen(
          seriesId: item.seriesId,
          tmdbServiceFactory: tmdbServiceFactory,
        ),
      ),
    );
  }
}

class _SeriesPoster extends StatelessWidget {
  const _SeriesPoster({required this.path});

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

String _statusLabel(WatchStatus status) {
  return switch (status) {
    WatchStatus.watching => 'Watching',
    WatchStatus.completed => 'Completed',
    WatchStatus.planToWatch => 'Plan to Watch',
    WatchStatus.onHold => 'On Hold',
  };
}

Color _statusColor(WatchStatus status) {
  return switch (status) {
    WatchStatus.watching => AppColors.primary,
    WatchStatus.completed => const Color(0xFF55C995),
    WatchStatus.planToWatch => const Color(0xFF70A7E8),
    WatchStatus.onHold => AppColors.ratingGold,
  };
}
