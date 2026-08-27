// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'edit_template.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class EditTemplateAdapter extends TypeAdapter<EditTemplate> {
  @override
  final int typeId = 4;

  @override
  EditTemplate read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return EditTemplate(
      id: fields[0] as String,
      name: fields[1] as String,
      movieId: fields[2] as int,
      timestampIds: (fields[3] as List).cast<String>(),
      createdAt: fields[4] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, EditTemplate obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.movieId)
      ..writeByte(3)
      ..write(obj.timestampIds)
      ..writeByte(4)
      ..write(obj.createdAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EditTemplateAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
