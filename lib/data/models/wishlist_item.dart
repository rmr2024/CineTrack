import 'package:hive/hive.dart';

part 'wishlist_item.g.dart';

@HiveType(typeId: 1)
class WishlistItem extends HiveObject {
  @HiveField(0)
  final int movieId;

  @HiveField(1)
  final DateTime addedAt;

  @HiveField(2)
  final String title;

  @HiveField(3)
  final String? posterPath;

  @HiveField(4)
  final String? backdropPath;

  @HiveField(5)
  final double voteAverage;

  @HiveField(6)
  final String? releaseDate;

  @HiveField(7)
  final List<String> genres;

  WishlistItem({
    required this.movieId,
    required this.addedAt,
    required this.title,
    this.posterPath,
    this.backdropPath,
    this.voteAverage = 0.0,
    this.releaseDate,
    this.genres = const [],
  });

  Map<String, dynamic> toJson() => {
        'movie_id': movieId,
        'added_at': addedAt.toIso8601String(),
        'title': title,
        'poster_path': posterPath,
        'backdrop_path': backdropPath,
        'vote_average': voteAverage,
        'release_date': releaseDate,
        'genres': genres,
      };
}
