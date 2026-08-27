import 'package:flutter_test/flutter_test.dart';
import 'package:cine_track/data/models/movie.dart';

void main() {
  group('Movie Model', () {
    test('fromJson parses correctly', () {
      final json = {
        'id': 1,
        'title': 'Test Movie',
        'overview': 'A test overview',
        'poster_path': '/poster.jpg',
        'backdrop_path': '/backdrop.jpg',
        'release_date': '2024-01-15',
        'genres': [{'id': 1, 'name': 'Action'}],
        'vote_average': 8.5,
      };

      final movie = Movie.fromJson(json);

      expect(movie.id, 1);
      expect(movie.title, 'Test Movie');
      expect(movie.overview, 'A test overview');
      expect(movie.posterPath, '/poster.jpg');
      expect(movie.backdropPath, '/backdrop.jpg');
      expect(movie.releaseDate, '2024-01-15');
      expect(movie.genres, contains('Action'));
      expect(movie.voteAverage, 8.5);
    });

    test('fromJson handles missing fields gracefully', () {
      final json = <String, dynamic>{'id': 1};
      final movie = Movie.fromJson(json);

      expect(movie.id, 1);
      expect(movie.title, '');
      expect(movie.overview, '');
      expect(movie.posterPath, isNull);
      expect(movie.genres, isEmpty);
      expect(movie.voteAverage, 0.0);
    });

    test('toJson round-trip preserves data', () {
      const movie = Movie(
        id: 1,
        title: 'Test',
        overview: 'Overview',
        posterPath: '/p.jpg',
        voteAverage: 7.5,
      );

      final json = movie.toJson();
      final restored = Movie.fromJson(json);

      expect(restored.id, movie.id);
      expect(restored.title, movie.title);
      expect(restored.overview, movie.overview);
      expect(restored.posterPath, movie.posterPath);
      expect(restored.voteAverage, movie.voteAverage);
    });

    test('equality is based on id', () {
      const m1 = Movie(id: 1, title: 'A');
      const m2 = Movie(id: 1, title: 'B');
      const m3 = Movie(id: 2, title: 'A');

      expect(m1, equals(m2));
      expect(m1, isNot(equals(m3)));
    });

    test('copyWith works correctly', () {
      const movie = Movie(id: 1, title: 'Original');
      final copy = movie.copyWith(title: 'Changed');

      expect(copy.id, 1);
      expect(copy.title, 'Changed');
    });

    test('fromJson parses genre_ids format', () {
      final json = {
        'id': 1,
        'title': 'Test',
        'genre_ids': [28, 12],
      };
      final movie = Movie.fromJson(json);
      expect(movie.genres, containsAll(['28', '12']));
    });
  });
}
