import 'package:cine_track/data/local/hive_boxes.dart';
import 'package:cine_track/data/models/edit_template.dart';
import 'package:cine_track/data/models/timestamp.dart';

class EditLabRepository {
  List<EditTimestamp> getAllTimestamps() {
    return HiveBoxes.timestampBox.values.toList();
  }

  List<EditTimestamp> getTimestampsForMovie(int movieId) {
    return HiveBoxes.timestampBox.values
        .where((t) => t.movieId == movieId)
        .toList()
      ..sort((a, b) => a.timeInSeconds.compareTo(b.timeInSeconds));
  }

  Future<void> addTimestamp(EditTimestamp timestamp) async {
    await HiveBoxes.timestampBox.put(timestamp.id, timestamp);
  }

  Future<void> deleteTimestamp(String id) async {
    await HiveBoxes.timestampBox.delete(id);
  }

  List<EditTemplate> getAllTemplates() {
    return HiveBoxes.templateBox.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<void> addTemplate(EditTemplate template) async {
    await HiveBoxes.templateBox.put(template.id, template);
  }

  Future<void> deleteTemplate(String id) async {
    await HiveBoxes.templateBox.delete(id);
  }

  List<EditTimestamp> getTrendingTimestamps() {
    return HiveBoxes.timestampBox.values.where((t) => !t.isPersonal).toList()
      ..sort((a, b) => b.popularity.compareTo(a.popularity));
  }
}
