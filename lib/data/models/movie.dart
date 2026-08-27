class Movie {
  final int id;
  final String title;
  final String overview;
  final String? posterPath;
  final String? backdropPath;
  final String? releaseDate;
  final List<String> genres;
  final double voteAverage;
  final String? director;
  final List<CastMember> cast;

  const Movie({
    required this.id,
    required this.title,
    this.overview = '',
    this.posterPath,
    this.backdropPath,
    this.releaseDate,
    this.genres = const [],
    this.voteAverage = 0.0,
    this.director,
    this.cast = const [],
  });

  factory Movie.fromJson(Map<String, dynamic> json) {
    return Movie(
      id: json['id'] ?? 0,
      title: json['title'] ?? json['name'] ?? '',
      overview: json['overview'] ?? '',
      posterPath: json['poster_path'],
      backdropPath: json['backdrop_path'],
      releaseDate: json['release_date'] ?? json['first_air_date'],
      genres: (json['genres'] as List<dynamic>?)
              ?.map((g) => g['name'] as String)
              .toList() ??
          (json['genre_ids'] as List<dynamic>?)
              ?.map((g) => g.toString())
              .toList() ??
          [],
      voteAverage: (json['vote_average'] ?? 0).toDouble(),
      director: null,
      cast: const [],
    );
  }

  factory Movie.fromDetailsJson(Map<String, dynamic> json, Map<String, dynamic>? creditsJson) {
    final cast = (creditsJson?['cast'] as List<dynamic>?)
            ?.take(10)
            .map((c) => CastMember.fromJson(c))
            .toList() ??
        [];
    final director = (creditsJson?['crew'] as List<dynamic>?)
        ?.cast<Map<String, dynamic>>()
        .firstWhere(
          (c) => c['job'] == 'Director',
          orElse: () => {},
        );
    return Movie(
      id: json['id'] ?? 0,
      title: json['title'] ?? '',
      overview: json['overview'] ?? '',
      posterPath: json['poster_path'],
      backdropPath: json['backdrop_path'],
      releaseDate: json['release_date'],
      genres: (json['genres'] as List<dynamic>?)
              ?.map((g) => g['name'] as String)
              .toList() ??
          [],
      voteAverage: (json['vote_average'] ?? 0).toDouble(),
      director: director?['name'] as String?,
      cast: cast,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'overview': overview,
        'poster_path': posterPath,
        'backdrop_path': backdropPath,
        'release_date': releaseDate,
        'genres': genres,
        'vote_average': voteAverage,
        'director': director,
      };

  Movie copyWith({
    int? id,
    String? title,
    String? overview,
    String? posterPath,
    String? backdropPath,
    String? releaseDate,
    List<String>? genres,
    double? voteAverage,
    String? director,
    List<CastMember>? cast,
  }) {
    return Movie(
      id: id ?? this.id,
      title: title ?? this.title,
      overview: overview ?? this.overview,
      posterPath: posterPath ?? this.posterPath,
      backdropPath: backdropPath ?? this.backdropPath,
      releaseDate: releaseDate ?? this.releaseDate,
      genres: genres ?? this.genres,
      voteAverage: voteAverage ?? this.voteAverage,
      director: director ?? this.director,
      cast: cast ?? this.cast,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Movie && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

class CastMember {
  final int id;
  final String name;
  final String? profilePath;
  final String character;

  const CastMember({
    required this.id,
    required this.name,
    this.profilePath,
    this.character = '',
  });

  factory CastMember.fromJson(Map<String, dynamic> json) {
    return CastMember(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      profilePath: json['profile_path'],
      character: json['character'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'profile_path': profilePath,
        'character': character,
      };
}
