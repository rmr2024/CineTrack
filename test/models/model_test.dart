import 'package:flutter_test/flutter_test.dart';
import 'package:cine_track/data/models/diary_entry.dart';
import 'package:cine_track/data/models/wishlist_item.dart';
import 'package:cine_track/data/models/timestamp.dart';
import 'package:cine_track/data/models/edit_template.dart';

void main() {
  group('DiaryEntry Model', () {
    test('creates with required fields', () {
      final entry = DiaryEntry(
        id: '1',
        movieId: 100,
        title: 'Test Movie',
        dateWatched: DateTime(2024, 6, 15),
        personalRating: 8.5,
        viewingMethod: ViewingMethod.theatre,
      );

      expect(entry.id, '1');
      expect(entry.movieId, 100);
      expect(entry.title, 'Test Movie');
      expect(entry.personalRating, 8.5);
      expect(entry.viewingMethod, ViewingMethod.theatre);
    });

    test('copyWith preserves unmodified fields', () {
      final entry = DiaryEntry(
        id: '1',
        movieId: 100,
        title: 'Original',
        dateWatched: DateTime(2024),
        personalRating: 7.0,
        viewingMethod: ViewingMethod.home,
      );

      final updated = entry.copyWith(title: 'Updated', personalRating: 9.0);

      expect(updated.title, 'Updated');
      expect(updated.personalRating, 9.0);
      expect(updated.id, '1');
      expect(updated.viewingMethod, ViewingMethod.home);
    });
  });

  group('WishlistItem Model', () {
    test('creates with required fields', () {
      final item = WishlistItem(
        movieId: 1,
        addedAt: DateTime(2024),
        title: 'Test',
      );

      expect(item.movieId, 1);
      expect(item.title, 'Test');
      expect(item.genres, isEmpty);
    });

    test('toJson produces expected output', () {
      final item = WishlistItem(
        movieId: 1,
        addedAt: DateTime(2024),
        title: 'Test',
        voteAverage: 8.0,
        genres: ['Action', 'Drama'],
      );

      final json = item.toJson();
      expect(json['movie_id'], 1);
      expect(json['title'], 'Test');
      expect(json['vote_average'], 8.0);
      expect(json['genres'], ['Action', 'Drama']);
    });
  });

  group('EditTimestamp Model', () {
    test('creates with required fields', () {
      final ts = EditTimestamp(
        id: 't1',
        movieId: 1,
        label: TimestampLabel.beatDrop,
        timeInSeconds: 120,
      );

      expect(ts.id, 't1');
      expect(ts.label, TimestampLabel.beatDrop);
      expect(ts.timeInSeconds, 120);
      expect(ts.isPersonal, false);
    });

    test('copyWith works', () {
      final ts = EditTimestamp(
        id: 't1',
        movieId: 1,
        label: TimestampLabel.intro,
        timeInSeconds: 0,
      );

      final updated = ts.copyWith(label: TimestampLabel.ending, timeInSeconds: 300);
      expect(updated.label, TimestampLabel.ending);
      expect(updated.timeInSeconds, 300);
      expect(updated.id, 't1');
    });
  });

  group('EditTemplate Model', () {
    test('creates with required fields', () {
      final template = EditTemplate(
        id: 'tpl1',
        name: 'My Edit',
        movieId: 1,
        timestampIds: ['t1', 't2'],
        createdAt: DateTime(2024),
      );

      expect(template.name, 'My Edit');
      expect(template.timestampIds, hasLength(2));
    });

    test('copyWith works', () {
      final template = EditTemplate(
        id: 'tpl1',
        name: 'Original',
        movieId: 1,
        timestampIds: [],
        createdAt: DateTime(2024),
      );

      final updated = template.copyWith(name: 'New Name');
      expect(updated.name, 'New Name');
      expect(updated.id, 'tpl1');
    });
  });
}
