// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'parking_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ParkingModelAdapter extends TypeAdapter<ParkingModel> {
  @override
  final int typeId = 1;

  @override
  ParkingModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ParkingModel(
      floor: fields[0] as String,
      block: fields[1] as String,
      photoPath: fields[2] as String,
      entryTime: fields[3] as DateTime,
      vehicleType: fields[7] as String,
      isFinished: fields[4] as bool,
      notes: fields[5] as String?,
      price: fields[6] as int,
      receiptPath: fields[8] as String?,
      latitude: fields[9] as double?,
      longitude: fields[10] as double?,
      address: fields[11] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, ParkingModel obj) {
    writer
      ..writeByte(12)
      ..writeByte(0)
      ..write(obj.floor)
      ..writeByte(1)
      ..write(obj.block)
      ..writeByte(2)
      ..write(obj.photoPath)
      ..writeByte(3)
      ..write(obj.entryTime)
      ..writeByte(4)
      ..write(obj.isFinished)
      ..writeByte(5)
      ..write(obj.notes)
      ..writeByte(6)
      ..write(obj.price)
      ..writeByte(7)
      ..write(obj.vehicleType)
      ..writeByte(8)
      ..write(obj.receiptPath)
      ..writeByte(9)
      ..write(obj.latitude)
      ..writeByte(10)
      ..write(obj.longitude)
      ..writeByte(11)
      ..write(obj.address);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ParkingModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
