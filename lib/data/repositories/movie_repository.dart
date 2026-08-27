import 'package:cine_track/core/network/api_exception.dart';
import 'package:cine_track/data/models/movie.dart';
import '../../core/constants/api_constants.dart';
import '../../core/network/api_client.dart';

class MovieRepository {
  final ApiClient _apiClient;

  MovieRepository(this._apiClient);

  Future<List<Movie>> searchMovies(String query, {int page = 1}) async {
    try {
      final data = await _apiClient.get(
        ApiConstants.searchMovies,
        queryParameters: {'query': query, 'page': page},
      );
      final results = data['results'] as List<dynamic>? ?? [];
      return results.map((json) => Movie.fromJson(json)).toList();
    } on ApiException {
      rethrow;
    }
  }

  Future<List<Movie>> discoverByGenre(int genreId, {int page = 1}) async {
    try {
      final data = await _apiClient.get(
        ApiConstants.discoverMovies,
        queryParameters: {'with_genres': genreId, 'page': page},
      );
      final results = data['results'] as List<dynamic>? ?? [];
      return results.map((json) => Movie.fromJson(json)).toList();
    } on ApiException {
      rethrow;
    }
  }

  Future<Movie> getMovieDetails(int id) async {
    try {
      final data = await _apiClient.get('${ApiConstants.movieDetails}/$id');
      Map<String, dynamic>? creditsData;
      try {
        creditsData = await _apiClient.get('${ApiConstants.movieCredits}/$id/credits');
      } catch (_) {}
      return Movie.fromDetailsJson(data, creditsData);
    } on ApiException {
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getGenres() async {
    try {
      final data = await _apiClient.get(ApiConstants.genreList);
      return (data['genres'] as List<dynamic>?)
              ?.map((g) => Map<String, dynamic>.from(g))
              .toList() ??
          [];
    } on ApiException {
      rethrow;
    }
  }

  Future<List<Movie>> getTrending() async {
    try {
      final data = await _apiClient.get('/trending/movie/week');
      final results = data['results'] as List<dynamic>? ?? [];
      return results.map((json) => Movie.fromJson(json)).toList();
    } on ApiException {
      rethrow;
    }
  }
}
