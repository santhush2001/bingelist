import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

class SeriesDetailsScreen extends StatefulWidget {
  const SeriesDetailsScreen({super.key});

  @override
  State<SeriesDetailsScreen> createState() => _SeriesDetailsScreenState();
}

class _SeriesDetailsScreenState extends State<SeriesDetailsScreen> {
  bool isInWatchlist = false;
  bool isFavourite = false;

  double personalRating = 8.0;

  int selectedSeason = 1;

  final List<Map<String, dynamic>> episodes = [
    {
      'number': 1,
      'title': 'Wednesday\'s Child Is Full of Woe',
      'duration': '59 min',
    },
    {'number': 2, 'title': 'Woe Is the Loneliest Number', 'duration': '46 min'},
    {'number': 3, 'title': 'Friend or Woe', 'duration': '44 min'},
    {'number': 4, 'title': 'Woe What a Night', 'duration': '49 min'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Series backdrop
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: AppColors.background,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFF62516F),
                      Color(0xFF302638),
                      AppColors.background,
                    ],
                  ),
                ),
                child: Stack(
                  children: [
                    const Center(
                      child: Icon(
                        Icons.nights_stay,
                        size: 110,
                        color: Colors.white70,
                      ),
                    ),
                    Positioned(
                      bottom: 20,
                      left: 20,
                      right: 20,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'WEDNESDAY',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 30,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '2022  •  2 Seasons  •  Comedy, Mystery',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 35),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Rating and status
                  Row(
                    children: [
                      const Icon(
                        Icons.star,
                        color: AppColors.ratingGold,
                        size: 20,
                      ),
                      const SizedBox(width: 5),
                      const Text(
                        '8.0/10',
                        style: TextStyle(
                          color: AppColors.primaryText,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'TMDB Rating',
                        style: AppTextStyles.bodyMedium,
                      ),
                    ],
                  ),

                  const SizedBox(height: 22),

                  // Watchlist and favourite buttons
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            setState(() {
                              isInWatchlist = !isInWatchlist;
                            });
                          },
                          icon: Icon(isInWatchlist ? Icons.check : Icons.add),
                          label: Text(
                            isInWatchlist ? 'In Watchlist' : 'Watchlist',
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
                        onPressed: () {
                          setState(() {
                            isFavourite = !isFavourite;
                          });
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

                  // Overview
                  const Text('Overview', style: AppTextStyles.titleLarge),
                  const SizedBox(height: 12),
                  const Text(
                    'Wednesday Addams is sent to Nevermore Academy, '
                    'a school for outcasts, where she attempts to '
                    'master her emerging psychic abilities, solve a '
                    'murder mystery, and uncover the secrets of her '
                    'family.',
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 14,
                      height: 1.7,
                    ),
                  ),

                  const SizedBox(height: 30),

                  // Personal rating
                  const Text('Your Rating', style: AppTextStyles.titleLarge),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Rate this series',
                              style: AppTextStyles.bodyLarge,
                            ),
                            Text(
                              '${personalRating.toStringAsFixed(1)}/10',
                              style: const TextStyle(
                                color: AppColors.ratingGold,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: personalRating,
                          min: 0,
                          max: 10,
                          divisions: 100,
                          activeColor: AppColors.primary,
                          onChanged: (value) {
                            setState(() {
                              personalRating = value;
                            });
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),

                  // Seasons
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
                        value: selectedSeason,
                        isExpanded: true,
                        dropdownColor: AppColors.surface,
                        items: [1, 2].map((season) {
                          return DropdownMenuItem<int>(
                            value: season,
                            child: Text('Season $season'),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() {
                              selectedSeason = value;
                            });
                          }
                        },
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  ...episodes.map((episode) {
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
                                '${episode['number']}',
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
                                  episode['title'],
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.bodyLarge.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  episode['duration'],
                                  style: AppTextStyles.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.play_circle_outline,
                            color: AppColors.secondaryText,
                            size: 25,
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
