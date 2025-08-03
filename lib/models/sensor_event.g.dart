// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sensor_event.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class SensorEventAdapter extends TypeAdapter<SensorEvent> {
  @override
  final int typeId = 0;

  @override
  SensorEvent read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return SensorEvent(
      appName: fields[0] as String,
      packageName: fields[1] as String,
      sensorType: fields[2] as SensorType,
      timestamp: fields[3] as DateTime,
      isActive: fields[4] as bool,
      duration: fields[5] as int,
    );
  }

  @override
  void write(BinaryWriter writer, SensorEvent obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.appName)
      ..writeByte(1)
      ..write(obj.packageName)
      ..writeByte(2)
      ..write(obj.sensorType)
      ..writeByte(3)
      ..write(obj.timestamp)
      ..writeByte(4)
      ..write(obj.isActive)
      ..writeByte(5)
      ..write(obj.duration);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SensorEventAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class SensorTypeAdapter extends TypeAdapter<SensorType> {
  @override
  final int typeId = 1;

  @override
  SensorType read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return SensorType.microphone;
      case 1:
        return SensorType.camera;
      case 2:
        return SensorType.location;
      case 3:
        return SensorType.clipboard;
      default:
        return SensorType.microphone;
    }
  }

  @override
  void write(BinaryWriter writer, SensorType obj) {
    switch (obj) {
      case SensorType.microphone:
        writer.writeByte(0);
        break;
      case SensorType.camera:
        writer.writeByte(1);
        break;
      case SensorType.location:
        writer.writeByte(2);
        break;
      case SensorType.clipboard:
        writer.writeByte(3);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SensorTypeAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
