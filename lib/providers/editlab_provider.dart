import 'package:flutter/material.dart';
import '../data/models/edit_template.dart';
import '../data/models/timestamp.dart';
import '../data/repositories/editlab_repository.dart';

class EditLabProvider extends ChangeNotifier {
  final EditLabRepository _repository;

  EditLabProvider(this._repository);

  List<EditTimestamp> get trendingTimestamps => _repository.getTrendingTimestamps();
  List<EditTemplate> get templates => _repository.getAllTemplates();

  List<EditTimestamp> getTimestampsForMovie(int movieId) {
    return _repository.getTimestampsForMovie(movieId);
  }

  List<EditTimestamp> getTrending() => _repository.getTrendingTimestamps();

  Future<void> addTimestamp(EditTimestamp timestamp) async {
    await _repository.addTimestamp(timestamp);
    notifyListeners();
  }

  Future<void> deleteTimestamp(String id) async {
    await _repository.deleteTimestamp(id);
    notifyListeners();
  }

  Future<void> addTemplate(EditTemplate template) async {
    await _repository.addTemplate(template);
    notifyListeners();
  }

  Future<void> deleteTemplate(String id) async {
    await _repository.deleteTemplate(id);
    notifyListeners();
  }
}
