import 'package:hive/hive.dart';

part 'diary_entry.g.dart';

@HiveType(typeId: 2)
class DiaryEntry extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final int movieId;

  @HiveField(2)
  final String title;

  @HiveField(3)
  final String? posterPath;

  @HiveField(4)
  final DateTime dateWatched;

  @HiveField(5)
  final double personalRating;

  @HiveField(6)
  final String reviewNotes;

  @HiveField(7)
  final ViewingMethod viewingMethod;

  @HiveField(8)
  final String? backdropPath;

  @HiveField(9)
  final String? releaseDate;

  @HiveField(10)
  final List<String> genres;

  DiaryEntry({
    required this.id,
    required this.movieId,
    required this.title,
    this.posterPath,
    required this.dateWatched,
    required this.personalRating,
    this.reviewNotes = '',
    required this.viewingMethod,
    this.backdropPath,
    this.releaseDate,
    this.genres = const [],
  });

  DiaryEntry copyWith({
    String? id,
    int? movieId,
    String? title,
    String? posterPath,
    DateTime? dateWatched,
    double? personalRating,
    String? reviewNotes,
    ViewingMethod? viewingMethod,
    String? backdropPath,
    String? releaseDate,
    List<String>? genres,
  }) {
    return DiaryEntry(
      id: id ?? this.id,
      movieId: movieId ?? this.movieId,
      title: title ?? this.title,
      posterPath: posterPath ?? this.posterPath,
      dateWatched: dateWatched ?? this.dateWatched,
      personalRating: personalRating ?? this.personalRating,
      reviewNotes: reviewNotes ?? this.reviewNotes,
      viewingMethod: viewingMethod ?? this.viewingMethod,
      backdropPath: backdropPath ?? this.backdropPath,
      releaseDate: releaseDate ?? this.releaseDate,
      genres: genres ?? this.genres,
    );
  }
}

@HiveType(typeId: 5)
enum ViewingMethod {
  @HiveField(0)
  theatre,

  @HiveField(1)
  home,
}
