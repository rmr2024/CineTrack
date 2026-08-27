import 'package:flutter_test/flutter_test.dart';
import 'package:cine_track/core/utils/validators.dart';

void main() {
  group('Validators', () {
    test('required returns error for empty string', () {
      expect(Validators.required(''), isNotNull);
      expect(Validators.required(null), isNotNull);
      expect(Validators.required('   '), isNotNull);
    });

    test('required returns null for valid string', () {
      expect(Validators.required('Hello'), isNull);
      expect(Validators.required('  Hello  '), isNull);
    });

    test('required uses custom field name', () {
      final error = Validators.required('', 'Title');
      expect(error, contains('Title'));
    });

    group('ratingRange', () {
      test('returns error for null', () {
        expect(Validators.ratingRange(null), isNotNull);
      });

      test('returns error for negative values', () {
        expect(Validators.ratingRange(-1), isNotNull);
      });

      test('returns error for values over 10', () {
        expect(Validators.ratingRange(11), isNotNull);
      });

      test('returns null for valid range', () {
        expect(Validators.ratingRange(0), isNull);
        expect(Validators.ratingRange(5.5), isNull);
        expect(Validators.ratingRange(10), isNull);
      });
    });

    group('dateNotFuture', () {
      test('returns error for null', () {
        expect(Validators.dateNotFuture(null), isNotNull);
      });

      test('returns error for future date', () {
        expect(Validators.dateNotFuture(DateTime.now().add(const Duration(days: 1))), isNotNull);
      });

      test('returns null for today', () {
        expect(Validators.dateNotFuture(DateTime.now()), isNull);
      });

      test('returns null for past date', () {
        expect(Validators.dateNotFuture(DateTime(2020)), isNull);
      });
    });

    group('timestampSeconds', () {
      test('returns error for null', () {
        expect(Validators.timestampSeconds(null), isNotNull);
      });

      test('returns error for negative', () {
        expect(Validators.timestampSeconds(-1), isNotNull);
      });

      test('returns error when exceeding max', () {
        expect(Validators.timestampSeconds(200, maxSeconds: 100), isNotNull);
      });

      test('returns null for valid value', () {
        expect(Validators.timestampSeconds(0), isNull);
        expect(Validators.timestampSeconds(60, maxSeconds: 120), isNull);
      });
    });

    group('maxLength', () {
      test('returns error when exceeded', () {
        expect(Validators.maxLength('abcde', 3), isNotNull);
      });

      test('returns null when within limit', () {
        expect(Validators.maxLength('ab', 3), isNull);
      });

      test('returns null for null', () {
        expect(Validators.maxLength(null, 3), isNull);
      });
    });

    group('templateName', () {
      test('returns error for empty', () {
        expect(Validators.templateName(''), isNotNull);
        expect(Validators.templateName(null), isNotNull);
      });

      test('returns error for short name', () {
        expect(Validators.templateName('a'), isNotNull);
      });

      test('returns null for valid name', () {
        expect(Validators.templateName('My Template'), isNull);
      });
    });
  });
}
