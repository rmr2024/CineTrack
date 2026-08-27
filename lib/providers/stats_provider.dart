import 'package:flutter/material.dart';
import '../core/utils/extensions.dart';
import '../data/models/diary_entry.dart';
import '../providers/diary_provider.dart';

class StatsProvider extends ChangeNotifier {
  final DiaryProvider _diaryProvider;

  StatsProvider({required this._diaryProvider});

  int get totalWatched => _diaryProvider.count;
  double get averageRating => _diaryProvider.averageRating;

  int get theatreCount =>
      _diaryProvider.entries.where((e) => e.viewingMethod == ViewingMethod.theatre).length;
  int get homeCount =>
      _diaryProvider.entries.where((e) => e.viewingMethod == ViewingMethod.home).length;

  Map<String, int> get genreCounts {
    final counts = <String, int>{};
    for (final entry in _diaryProvider.entries) {
      for (final genre in entry.genres) {
        counts[genre] = (counts[genre] ?? 0) + 1;
      }
    }
    final sorted = MapEntryIterableExtension(counts.entries.toList())
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Map.fromEntries(sorted.take(10));
  }

  Map<int, int> get monthlyCounts {
    final counts = <int, int>{};
    for (final entry in _diaryProvider.entries) {
      final month = entry.dateWatched.month;
      counts[month] = (counts[month] ?? 0) + 1;
    }
    return counts;
  }

  Map<int, int> get yearlyCounts {
    final counts = <int, int>{};
    for (final entry in _diaryProvider.entries) {
      final year = entry.dateWatched.year;
      counts[year] = (counts[year] ?? 0) + 1;
    }
    return counts;
  }

  List<DiaryEntry> get highestRated {
    final sorted = List<DiaryEntry>.from(_diaryProvider.entries)
      ..sort((a, b) => b.personalRating.compareTo(a.personalRating));
    return sorted.take(5).toList();
  }

  int get thisMonthCount =>
      _diaryProvider.entries.where((e) => e.dateWatched.isThisMonth).length;
}

extension MapEntryIterableExtension<K, V> on List<MapEntry<K, V>> {
  List<MapEntry<K, V>> toList() => this;
}
