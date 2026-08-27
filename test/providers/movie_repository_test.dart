import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:cine_track/core/network/api_client.dart';
import 'package:cine_track/core/network/api_exception.dart';
import 'package:cine_track/data/repositories/movie_repository.dart';

class MockApiClient extends Mock implements ApiClient {}

void main() {
  late MockApiClient mockApiClient;
  late MovieRepository repository;

  setUp(() {
    mockApiClient = MockApiClient();
    repository = MovieRepository(mockApiClient);
  });

  group('MovieRepository', () {
    test('searchMovies returns list of movies', () async {
      when(() => mockApiClient.get(
        '/search/movie',
        queryParameters: {'query': 'batman', 'page': 1},
      )).thenAnswer((_) async => {
        'results': [
          {'id': 1, 'title': 'Batman Begins'},
          {'id': 2, 'title': 'The Dark Knight'},
        ],
      });

      final results = await repository.searchMovies('batman');

      expect(results, hasLength(2));
      expect(results[0].title, 'Batman Begins');
      expect(results[1].title, 'The Dark Knight');
    });

    test('searchMovies returns empty list when no results', () async {
      when(() => mockApiClient.get(
        '/search/movie',
        queryParameters: {'query': 'xyz', 'page': 1},
      )).thenAnswer((_) async => {'results': []});

      final results = await repository.searchMovies('xyz');

      expect(results, isEmpty);
    });

    test('searchMovies throws ApiException on error', () async {
      when(() => mockApiClient.get(
        '/search/movie',
        queryParameters: {'query': 'batman', 'page': 1},
      )).thenThrow(ApiException.fromStatusCode(401));

      expect(
        () => repository.searchMovies('batman'),
        throwsA(isA<ApiException>()),
      );
    });

    test('getMovieDetails returns movie with credits', () async {
      when(() => mockApiClient.get('/movie/1')).thenAnswer((_) async => {
        'id': 1,
        'title': 'Test Movie',
        'overview': 'Overview',
      });
      when(() => mockApiClient.get('/movie/1/credits')).thenAnswer((_) async => {
        'cast': [
          {'id': 10, 'name': 'Actor One', 'character': 'Hero'},
        ],
        'crew': [
          {'job': 'Director', 'name': 'Director One'},
        ],
      });

      final movie = await repository.getMovieDetails(1);

      expect(movie.id, 1);
      expect(movie.title, 'Test Movie');
      expect(movie.director, 'Director One');
      expect(movie.cast, hasLength(1));
      expect(movie.cast[0].name, 'Actor One');
    });

    test('discoverByGenre returns movies', () async {
      when(() => mockApiClient.get(
        '/discover/movie',
        queryParameters: {'with_genres': 28, 'page': 1},
      )).thenAnswer((_) async => {
        'results': [
          {'id': 1, 'title': 'Action Movie'},
        ],
      });

      final results = await repository.discoverByGenre(28);

      expect(results, hasLength(1));
      expect(results[0].title, 'Action Movie');
    });
  });
}
