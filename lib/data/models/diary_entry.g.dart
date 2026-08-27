// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'diary_entry.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class DiaryEntryAdapter extends TypeAdapter<DiaryEntry> {
  @override
  final int typeId = 2;

  @override
  DiaryEntry read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return DiaryEntry(
      id: fields[0] as String,
      movieId: fields[1] as int,
      title: fields[2] as String,
      posterPath: fields[3] as String?,
      dateWatched: fields[4] as DateTime,
      personalRating: fields[5] as double,
      reviewNotes: fields[6] as String,
      viewingMethod: fields[7] as ViewingMethod,
      backdropPath: fields[8] as String?,
      releaseDate: fields[9] as String?,
      genres: (fields[10] as List).cast<String>(),
    );
  }

  @override
  void write(BinaryWriter writer, DiaryEntry obj) {
    writer
      ..writeByte(11)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.movieId)
      ..writeByte(2)
      ..write(obj.title)
      ..writeByte(3)
      ..write(obj.posterPath)
      ..writeByte(4)
      ..write(obj.dateWatched)
      ..writeByte(5)
      ..write(obj.personalRating)
      ..writeByte(6)
      ..write(obj.reviewNotes)
      ..writeByte(7)
      ..write(obj.viewingMethod)
      ..writeByte(8)
      ..write(obj.backdropPath)
      ..writeByte(9)
      ..write(obj.releaseDate)
      ..writeByte(10)
      ..write(obj.genres);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DiaryEntryAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class ViewingMethodAdapter extends TypeAdapter<ViewingMethod> {
  @override
  final int typeId = 5;

  @override
  ViewingMethod read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return ViewingMethod.theatre;
      case 1:
        return ViewingMethod.home;
      default:
        return ViewingMethod.theatre;
    }
  }

  @override
  void write(BinaryWriter writer, ViewingMethod obj) {
    switch (obj) {
      case ViewingMethod.theatre:
        writer.writeByte(0);
        break;
      case ViewingMethod.home:
        writer.writeByte(1);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ViewingMethodAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
