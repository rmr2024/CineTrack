import 'package:cine_track/data/local/hive_boxes.dart';
import 'package:cine_track/data/models/diary_entry.dart';

class DiaryRepository {
  List<DiaryEntry> getAll() {
    return HiveBoxes.diaryBox.values.toList()
      ..sort((a, b) => b.dateWatched.compareTo(a.dateWatched));
  }

  Future<void> add(DiaryEntry entry) async {
    await HiveBoxes.diaryBox.put(entry.id, entry);
  }

  Future<void> update(DiaryEntry entry) async {
    await HiveBoxes.diaryBox.put(entry.id, entry);
  }

  Future<void> delete(String id) async {
    await HiveBoxes.diaryBox.delete(id);
  }

  int get count => HiveBoxes.diaryBox.length;

  double get averageRating {
    final entries = HiveBoxes.diaryBox.values.toList();
    if (entries.isEmpty) return 0.0;
    final total = entries.fold(0.0, (sum, e) => sum + e.personalRating);
    return total / entries.length;
  }
}
