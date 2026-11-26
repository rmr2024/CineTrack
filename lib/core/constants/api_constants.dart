class ApiConstants {
  ApiConstants._();

  // Supplied at build time so no secrets are bundled as app assets:
  //   flutter run --dart-define=TMDB_API_KEY=your_key
  // CI passes the TMDB_API_KEY repository secret the same way.
  static const String apiKey = String.fromEnvironment('TMDB_API_KEY');
  static const String baseUrl =
      String.fromEnvironment('TMDB_BASE_URL', defaultValue: 'https://api.themoviedb.org/3');
  static const String imageBaseUrl =
      String.fromEnvironment('TMDB_IMAGE_BASE_URL', defaultValue: 'https://image.tmdb.org/t/p');

  static String posterUrl(String? path, {String size = 'w342'}) {
    if (path == null || path.isEmpty) return '';
    return '$imageBaseUrl/$size$path';
  }

  static String backdropUrl(String? path, {String size = 'w780'}) {
    if (path == null || path.isEmpty) return '';
    return '$imageBaseUrl/$size$path';
  }

  static String profileUrl(String? path, {String size = 'w185'}) {
    if (path == null || path.isEmpty) return '';
    return '$imageBaseUrl/$size$path';
  }

  static const String searchMovies = '/search/movie';
  static const String discoverMovies = '/discover/movie';
  static const String movieDetails = '/movie';
  static const String movieCredits = '/movie';
  static const String genreList = '/genre/movie/list';
}
