import 'package:flutter/material.dart';
import '../core/network/api_exception.dart';
import '../data/models/movie.dart';
import '../data/repositories/movie_repository.dart';

enum ApiState { idle, loading, success, empty, error }

class MovieProvider extends ChangeNotifier {
  final MovieRepository _repository;

  MovieProvider(this._repository);

  List<Movie> _searchResults = [];
  List<Movie> get searchResults => _searchResults;

  List<Movie> _trending = [];
  List<Movie> get trending => _trending;

  List<Map<String, dynamic>> _genres = [];
  List<Map<String, dynamic>> get genres => _genres;

  final List<int> _selectedGenreIds = [];
  List<int> get selectedGenreIds => _selectedGenreIds;

  Movie? _selectedMovie;
  Movie? get selectedMovie => _selectedMovie;

  ApiState _searchState = ApiState.idle;
  ApiState get searchState => _searchState;

  ApiState _trendingState = ApiState.idle;
  ApiState get trendingState => _trendingState;

  ApiState _detailState = ApiState.idle;
  ApiState get detailState => _detailState;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  int _currentPage = 1;
  bool _hasMore = true;
  bool get hasMore => _hasMore;

  String _currentQuery = '';

  Future<void> searchMovies(String query) async {
    if (query.trim().isEmpty) {
      _searchResults = [];
      _searchState = ApiState.idle;
      notifyListeners();
      return;
    }

    _currentQuery = query;
    _currentPage = 1;
    _searchState = ApiState.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await _repository.searchMovies(query);
      _searchResults = results;
      _searchState = results.isEmpty ? ApiState.empty : ApiState.success;
      _hasMore = results.length >= 20;
    } on ApiException catch (e) {
      _searchState = ApiState.error;
      _errorMessage = e.message;
    } catch (e) {
      _searchState = ApiState.error;
      _errorMessage = 'An unexpected error occurred';
    }
    notifyListeners();
  }

  Future<void> loadMoreSearch() async {
    if (_searchState != ApiState.success || !_hasMore) return;
    _currentPage++;
    try {
      final results = await _repository.searchMovies(_currentQuery, page: _currentPage);
      _searchResults.addAll(results);
      _hasMore = results.length >= 20;
    } on ApiException {
      _currentPage--;
    }
    notifyListeners();
  }

  Future<void> discoverByGenre() async {
    _searchState = ApiState.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = <Movie>[];
      if (_selectedGenreIds.isEmpty) {
        final trending = await _repository.getTrending();
        results.addAll(trending);
      } else {
        for (final genreId in _selectedGenreIds) {
          final r = await _repository.discoverByGenre(genreId);
          results.addAll(r);
        }
      }
      final uniqueIds = <int>{};
      _searchResults = results.where((m) => uniqueIds.add(m.id)).toList();
      _searchState = _searchResults.isEmpty ? ApiState.empty : ApiState.success;
    } on ApiException catch (e) {
      _searchState = ApiState.error;
      _errorMessage = e.message;
    } catch (e) {
      _searchState = ApiState.error;
      _errorMessage = 'An unexpected error occurred';
    }
    notifyListeners();
  }

  void toggleGenre(int genreId) {
    if (_selectedGenreIds.contains(genreId)) {
      _selectedGenreIds.remove(genreId);
    } else {
      _selectedGenreIds.add(genreId);
    }
    discoverByGenre();
  }

  void clearGenres() {
    _selectedGenreIds.clear();
    discoverByGenre();
  }

  Future<void> loadTrending() async {
    _trendingState = ApiState.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      _trending = await _repository.getTrending();
      _trendingState = _trending.isEmpty ? ApiState.empty : ApiState.success;
    } on ApiException catch (e) {
      _trendingState = ApiState.error;
      _errorMessage = e.message;
    } catch (e) {
      _trendingState = ApiState.error;
      _errorMessage = 'An unexpected error occurred';
    }
    notifyListeners();
  }

  Future<void> loadGenres() async {
    try {
      _genres = await _repository.getGenres();
    } catch (_) {}
    notifyListeners();
  }

  Future<void> getMovieDetails(int id) async {
    _detailState = ApiState.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      _selectedMovie = await _repository.getMovieDetails(id);
      _detailState = ApiState.success;
    } on ApiException catch (e) {
      _detailState = ApiState.error;
      _errorMessage = e.message;
    } catch (e) {
      _detailState = ApiState.error;
      _errorMessage = 'An unexpected error occurred';
    }
    notifyListeners();
  }

  void clearSelectedMovie() {
    _selectedMovie = null;
  }
}
