import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'BingeList',
                        style: TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryText,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'YOUR SERIES COLLECTION',
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.5,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: () {},
                    icon: const Icon(
                      Icons.notifications_none,
                      size: 28,
                      color: AppColors.primaryText,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 28),

              // Welcome section
              const Text('Welcome back!', style: AppTextStyles.headlineLarge),
              const SizedBox(height: 6),
              const Text(
                'Ready for your next episode?',
                style: AppTextStyles.bodyMedium,
              ),

              const SizedBox(height: 24),

              // Statistics
              const Text('Your Activity', style: AppTextStyles.titleLarge),
              const SizedBox(height: 14),

              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      icon: Icons.tv_outlined,
                      value: '08',
                      label: 'Watching',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatCard(
                      icon: Icons.check_circle_outline,
                      value: '24',
                      label: 'Completed',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatCard(
                      icon: Icons.movie_outlined,
                      value: '32',
                      label: 'Total',
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 30),

              // Continue Watching
              _SectionHeader(
                title: 'Continue Watching',
                action: 'See All',
                onTap: () {},
              ),

              const SizedBox(height: 14),

              SizedBox(
                height: 205,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: const [
                    _SeriesCard(
                      title: 'Breaking Bad',
                      episode: 'S02 E05',
                      progress: 0.65,
                      color: Color(0xFF355B45),
                    ),
                    _SeriesCard(
                      title: 'Stranger Things',
                      episode: 'S03 E04',
                      progress: 0.40,
                      color: Color(0xFF713A48),
                    ),
                    _SeriesCard(
                      title: 'Dark',
                      episode: 'S01 E08',
                      progress: 0.85,
                      color: Color(0xFF35445F),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),

              // Trending section
              _SectionHeader(
                title: 'Trending Series',
                action: 'Explore',
                onTap: () {},
              ),

              const SizedBox(height: 14),

              SizedBox(
                height: 190,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: const [
                    _TrendingCard(
                      title: 'Wednesday',
                      rating: '8.0',
                      color: Color(0xFF493B59),
                    ),
                    _TrendingCard(
                      title: 'The Last of Us',
                      rating: '8.7',
                      color: Color(0xFF536047),
                    ),
                    _TrendingCard(
                      title: 'The Boys',
                      rating: '8.6',
                      color: Color(0xFF6B4539),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),

              // Recently added
              _SectionHeader(
                title: 'Recently Added',
                action: 'See All',
                onTap: () {},
              ),

              const SizedBox(height: 14),

              SizedBox(
                height: 190,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: const [
                    _RecentlyAddedCard(
                      title: 'Fallout',
                      addedLabel: 'Added today',
                      color: Color(0xFF69503A),
                    ),
                    _RecentlyAddedCard(
                      title: 'Shogun',
                      addedLabel: 'Added yesterday',
                      color: Color(0xFF6A3F42),
                    ),
                    _RecentlyAddedCard(
                      title: 'The Bear',
                      addedLabel: 'Added this week',
                      color: Color(0xFF465A48),
                    ),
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

// Statistics card
class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.primary, size: 23),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.secondaryText,
            ),
          ),
        ],
      ),
    );
  }
}

// Section heading
class _SectionHeader extends StatelessWidget {
  final String title;
  final String action;
  final VoidCallback onTap;

  const _SectionHeader({
    required this.title,
    required this.action,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: AppTextStyles.titleLarge),
        TextButton(
          onPressed: onTap,
          child: Text(action, style: const TextStyle(color: AppColors.primary)),
        ),
      ],
    );
  }
}

// Continue watching card
class _SeriesCard extends StatelessWidget {
  final String title;
  final String episode;
  final double progress;
  final Color color;

  const _SeriesCard({
    required this.title,
    required this.episode,
    required this.progress,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 155,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: color,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(14),
                ),
              ),
              child: const Center(
                child: Icon(
                  Icons.movie_outlined,
                  size: 45,
                  color: Colors.white70,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(episode, style: AppTextStyles.bodyMedium),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: progress,
                  backgroundColor: AppColors.divider,
                  color: AppColors.primary,
                  minHeight: 4,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Trending series card
class _TrendingCard extends StatelessWidget {
  final String title;
  final String rating;
  final Color color;

  const _TrendingCard({
    required this.title,
    required this.rating,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 125,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Stack(
        children: [
          Center(
            child: Icon(
              Icons.local_movies_outlined,
              size: 42,
              color: Colors.white.withValues(alpha: 0.6),
            ),
          ),
          Positioned(
            left: 9,
            right: 9,
            bottom: 10,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.star,
                      color: AppColors.ratingGold,
                      size: 15,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      rating,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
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

class _RecentlyAddedCard extends StatelessWidget {
  final String title;
  final String addedLabel;
  final Color color;

  const _RecentlyAddedCard({
    required this.title,
    required this.addedLabel,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 125,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Stack(
        children: [
          const Center(
            child: Icon(
              Icons.local_movies_outlined,
              size: 42,
              color: Colors.white70,
            ),
          ),
          Positioned(
            left: 9,
            right: 9,
            bottom: 10,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  addedLabel,
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
                const SizedBox(height: 5),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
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
