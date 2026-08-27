import 'package:flutter/material.dart';
import '../data/models/diary_entry.dart';
import '../data/repositories/diary_repository.dart';

class DiaryProvider extends ChangeNotifier {
  final DiaryRepository _repository;

  DiaryProvider(this._repository);

  List<DiaryEntry> get entries => _repository.getAll();
  int get count => _repository.count;
  double get averageRating => _repository.averageRating;

  ViewingMethod? _filterMethod;
  ViewingMethod? get filterMethod => _filterMethod;

  int? _filterYear;
  int? get filterYear => _filterYear;

  List<DiaryEntry> get filteredEntries {
    var result = entries;
    if (_filterMethod != null) {
      result = result.where((e) => e.viewingMethod == _filterMethod).toList();
    }
    if (_filterYear != null) {
      result = result.where((e) => e.dateWatched.year == _filterYear).toList();
    }
    return result;
  }

  List<DiaryEntry> get recentlyWatched => entries.take(10).toList();

  void setFilterMethod(ViewingMethod? method) {
    _filterMethod = method;
    notifyListeners();
  }

  void setFilterYear(int? year) {
    _filterYear = year;
    notifyListeners();
  }

  Future<void> addEntry(DiaryEntry entry) async {
    await _repository.add(entry);
    notifyListeners();
  }

  Future<void> updateEntry(DiaryEntry entry) async {
    await _repository.update(entry);
    notifyListeners();
  }

  Future<void> deleteEntry(String id) async {
    await _repository.delete(id);
    notifyListeners();
  }
}
