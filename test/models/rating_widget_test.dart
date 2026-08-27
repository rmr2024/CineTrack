import 'package:flutter_test/flutter_test.dart';
import 'package:cine_track/widgets/rating_widget.dart';
import 'package:flutter/material.dart';

void main() {
  group('RatingDisplay Widget', () {
    testWidgets('displays rating value', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RatingDisplay(value: 8.5, isDark: true),
          ),
        ),
      );

      expect(find.text('8.5'), findsOneWidget);
    });

    testWidgets('displays formatted rating', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RatingDisplay(value: 7.0, isDark: false),
          ),
        ),
      );

      expect(find.text('7.0'), findsOneWidget);
    });
  });

  group('RatingInput Widget', () {
    testWidgets('displays current value', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RatingInput(
              value: 5.0,
              onChanged: (_) {},
              isDark: true,
            ),
          ),
        ),
      );

      expect(find.text('5.0'), findsOneWidget);
      expect(find.text('/ 10'), findsOneWidget);
    });
  });
}
