import 'package:flutter/material.dart';

import '../core/theme/colors.dart';

class PosterCarousel extends StatelessWidget {
  final List<CarouselItem> items;
  final bool isDark;

  const PosterCarousel({
    super.key,
    required this.items,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 220,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          return Container(
            width: 140,
            margin: const EdgeInsets.only(right: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(4),
                        bottomRight: Radius.circular(12),
                      ),
                      image: item.posterPath != null
                          ? DecorationImage(
                              image: NetworkImage(
                                'https://image.tmdb.org/t/p/w342${item.posterPath}',
                              ),
                              fit: BoxFit.cover,
                            )
                          : null,
                      color: isDark ? AppColors.surface : AppColors.lightSurface,
                    ),
                    child: item.posterPath == null
                        ? const Center(
                            child: Icon(Icons.movie_rounded,
                                size: 32, color: AppColors.textSecondary),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  item.title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.textPrimary : AppColors.lightTextPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (item.subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    item.subtitle!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.accentRed,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class CarouselItem {
  final int id;
  final String title;
  final String? posterPath;
  final String? subtitle;

  const CarouselItem({
    required this.id,
    required this.title,
    this.posterPath,
    this.subtitle,
  });
}
