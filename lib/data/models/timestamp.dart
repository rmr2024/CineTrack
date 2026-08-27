import 'package:hive/hive.dart';

part 'timestamp.g.dart';

@HiveType(typeId: 3)
class EditTimestamp extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final int movieId;

  @HiveField(2)
  final TimestampLabel label;

  @HiveField(3)
  final int timeInSeconds;

  @HiveField(4)
  final String songName;

  @HiveField(5)
  final bool isPersonal;

  @HiveField(6)
  final int popularity;

  @HiveField(7)
  final String? movieTitle;

  @HiveField(8)
  final String? moviePosterPath;

  EditTimestamp({
    required this.id,
    required this.movieId,
    required this.label,
    required this.timeInSeconds,
    this.songName = '',
    this.isPersonal = false,
    this.popularity = 0,
    this.movieTitle,
    this.moviePosterPath,
  });

  EditTimestamp copyWith({
    String? id,
    int? movieId,
    TimestampLabel? label,
    int? timeInSeconds,
    String? songName,
    bool? isPersonal,
    int? popularity,
    String? movieTitle,
    String? moviePosterPath,
  }) {
    return EditTimestamp(
      id: id ?? this.id,
      movieId: movieId ?? this.movieId,
      label: label ?? this.label,
      timeInSeconds: timeInSeconds ?? this.timeInSeconds,
      songName: songName ?? this.songName,
      isPersonal: isPersonal ?? this.isPersonal,
      popularity: popularity ?? this.popularity,
      movieTitle: movieTitle ?? this.movieTitle,
      moviePosterPath: moviePosterPath ?? this.moviePosterPath,
    );
  }
}

@HiveType(typeId: 6)
enum TimestampLabel {
  @HiveField(0)
  intro,

  @HiveField(1)
  beatDrop,

  @HiveField(2)
  transition,

  @HiveField(3)
  emotional,

  @HiveField(4)
  ending,
}
