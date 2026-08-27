import 'package:hive/hive.dart';

part 'edit_template.g.dart';

@HiveType(typeId: 4)
class EditTemplate extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final int movieId;

  @HiveField(3)
  final List<String> timestampIds;

  @HiveField(4)
  final DateTime createdAt;

  EditTemplate({
    required this.id,
    required this.name,
    required this.movieId,
    required this.timestampIds,
    required this.createdAt,
  });

  EditTemplate copyWith({
    String? id,
    String? name,
    int? movieId,
    List<String>? timestampIds,
    DateTime? createdAt,
  }) {
    return EditTemplate(
      id: id ?? this.id,
      name: name ?? this.name,
      movieId: movieId ?? this.movieId,
      timestampIds: timestampIds ?? this.timestampIds,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
