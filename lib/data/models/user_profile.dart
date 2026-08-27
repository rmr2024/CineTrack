import 'package:hive/hive.dart';

part 'user_profile.g.dart';

@HiveType(typeId: 7)
class UserProfile extends HiveObject {
  @HiveField(0)
  String name;

  @HiveField(1)
  List<String> favoriteGenres;

  @HiveField(2)
  List<String> favoriteDirectors;

  @HiveField(3)
  List<String> favoriteActors;

  @HiveField(4)
  String themeMode;

  UserProfile({
    this.name = 'Cinephile',
    this.favoriteGenres = const [],
    this.favoriteDirectors = const [],
    this.favoriteActors = const [],
    this.themeMode = 'dark',
  });

  UserProfile copyWith({
    String? name,
    List<String>? favoriteGenres,
    List<String>? favoriteDirectors,
    List<String>? favoriteActors,
    String? themeMode,
  }) {
    return UserProfile(
      name: name ?? this.name,
      favoriteGenres: favoriteGenres ?? this.favoriteGenres,
      favoriteDirectors: favoriteDirectors ?? this.favoriteDirectors,
      favoriteActors: favoriteActors ?? this.favoriteActors,
      themeMode: themeMode ?? this.themeMode,
    );
  }
}
