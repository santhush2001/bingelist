import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../series_details/presentation/screens/series_details_screen.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final TextEditingController _searchController = TextEditingController();

  String selectedCategory = 'All';

  final List<String> categories = [
    'All',
    'Action',
    'Drama',
    'Comedy',
    'Sci-Fi',
    'Thriller',
  ];

  final List<Map<String, dynamic>> series = [
    {
      'title': 'Wednesday',
      'genre': 'Comedy',
      'rating': '8.0',
      'year': '2022',
      'color': const Color(0xFF453A55),
      'icon': Icons.nights_stay,
    },
    {
      'title': 'The Last of Us',
      'genre': 'Drama',
      'rating': '8.7',
      'year': '2023',
      'color': const Color(0xFF526B49),
      'icon': Icons.eco,
    },
    {
      'title': 'The Boys',
      'genre': 'Action',
      'rating': '8.6',
      'year': '2019',
      'color': const Color(0xFF713B35),
      'icon': Icons.flash_on,
    },
    {
      'title': 'Dark',
      'genre': 'Sci-Fi',
      'rating': '8.7',
      'year': '2017',
      'color': const Color(0xFF35465A),
      'icon': Icons.blur_on,
    },
    {
      'title': 'Breaking Bad',
      'genre': 'Drama',
      'rating': '9.5',
      'year': '2008',
      'color': const Color(0xFF8A7842),
      'icon': Icons.science,
    },
    {
      'title': 'Stranger Things',
      'genre': 'Sci-Fi',
      'rating': '8.7',
      'year': '2016',
      'color': const Color(0xFF793B43),
      'icon': Icons.electric_bolt,
    },
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredSeries = series.where((show) {
      final matchesCategory =
          selectedCategory == 'All' || show['genre'] == selectedCategory;

      final matchesSearch = show['title'].toString().toLowerCase().contains(
        _searchController.text.toLowerCase(),
      );

      return matchesCategory && matchesSearch;
    }).toList();

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              const Text('Discover', style: AppTextStyles.headlineLarge),
              const SizedBox(height: 6),
              const Text(
                'Find your next favourite series.',
                style: AppTextStyles.bodyMedium,
              ),

              const SizedBox(height: 24),

              // Search bar
              TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                style: AppTextStyles.bodyLarge,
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
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Categories
              const Text('Genres', style: AppTextStyles.titleLarge),
              const SizedBox(height: 14),

              SizedBox(
                height: 42,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final category = categories[index];
                    final isSelected = selectedCategory == category;

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          selectedCategory = category;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Text(
                          category,
                          style: TextStyle(
                            color: AppColors.primaryText,
                            fontSize: 13,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 28),

              // Series section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Explore Series', style: AppTextStyles.titleLarge),
                  Text(
                    '${filteredSeries.length} results',
                    style: AppTextStyles.bodyMedium,
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Series grid
              if (filteredSeries.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(30),
                    child: Text(
                      'No series found.',
                      style: AppTextStyles.bodyMedium,
                    ),
                  ),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filteredSeries.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 20,
                    childAspectRatio: 0.65,
                  ),
                  itemBuilder: (context, index) {
                    final show = filteredSeries[index];

                    return _DiscoverSeriesCard(
                      show: show,
                      onTap: show['title'] == 'Wednesday'
                          ? () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const SeriesDetailsScreen(),
                                ),
                              );
                            }
                          : null,
                    );
                  },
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
  final VoidCallback? onTap;

  const _DiscoverSeriesCard({required this.show, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: show['color'],
                borderRadius: BorderRadius.circular(14),
              ),
              child: Stack(
                children: [
                  Center(
                    child: Icon(
                      show['icon'],
                      size: 65,
                      color: Colors.white.withValues(alpha: 0.75),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.star,
                            color: AppColors.ratingGold,
                            size: 13,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            show['rating'],
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 10),

          Text(
            show['title'],
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.titleLarge.copyWith(fontSize: 15),
          ),

          const SizedBox(height: 5),

          Text(
            '${show['year']} • ${show['genre']}',
            style: AppTextStyles.bodyMedium,
          ),
        ],
      ),
    );
  }
}
