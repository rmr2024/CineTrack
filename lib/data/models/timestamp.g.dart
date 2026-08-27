// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'timestamp.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class EditTimestampAdapter extends TypeAdapter<EditTimestamp> {
  @override
  final int typeId = 3;

  @override
  EditTimestamp read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return EditTimestamp(
      id: fields[0] as String,
      movieId: fields[1] as int,
      label: fields[2] as TimestampLabel,
      timeInSeconds: fields[3] as int,
      songName: fields[4] as String,
      isPersonal: fields[5] as bool,
      popularity: fields[6] as int,
      movieTitle: fields[7] as String?,
      moviePosterPath: fields[8] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, EditTimestamp obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.movieId)
      ..writeByte(2)
      ..write(obj.label)
      ..writeByte(3)
      ..write(obj.timeInSeconds)
      ..writeByte(4)
      ..write(obj.songName)
      ..writeByte(5)
      ..write(obj.isPersonal)
      ..writeByte(6)
      ..write(obj.popularity)
      ..writeByte(7)
      ..write(obj.movieTitle)
      ..writeByte(8)
      ..write(obj.moviePosterPath);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EditTimestampAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class TimestampLabelAdapter extends TypeAdapter<TimestampLabel> {
  @override
  final int typeId = 6;

  @override
  TimestampLabel read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return TimestampLabel.intro;
      case 1:
        return TimestampLabel.beatDrop;
      case 2:
        return TimestampLabel.transition;
      case 3:
        return TimestampLabel.emotional;
      case 4:
        return TimestampLabel.ending;
      default:
        return TimestampLabel.intro;
    }
  }

  @override
  void write(BinaryWriter writer, TimestampLabel obj) {
    switch (obj) {
      case TimestampLabel.intro:
        writer.writeByte(0);
        break;
      case TimestampLabel.beatDrop:
        writer.writeByte(1);
        break;
      case TimestampLabel.transition:
        writer.writeByte(2);
        break;
      case TimestampLabel.emotional:
        writer.writeByte(3);
        break;
      case TimestampLabel.ending:
        writer.writeByte(4);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TimestampLabelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
