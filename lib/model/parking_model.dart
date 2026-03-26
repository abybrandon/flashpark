import 'package:hive/hive.dart';

part 'parking_model.g.dart';

@HiveType(typeId: 1)
class ParkingModel extends HiveObject {
  @HiveField(0)
  String floor;
  @HiveField(1)
  String block;
  @HiveField(2)
  String photoPath;
  @HiveField(3)
  DateTime entryTime;
  @HiveField(4)
  bool isFinished;
  @HiveField(5)
  String? notes;
  @HiveField(6)
  int price; 
  @HiveField(7)
  String vehicleType;
  @HiveField(8)
  String? receiptPath;
  @HiveField(9)
  double? latitude;
  @HiveField(10)
  double? longitude;
  @HiveField(11) // Tambahan Field Alamat
  String? address;

  ParkingModel({
    required this.floor,
    required this.block,
    required this.photoPath,
    required this.entryTime,
    required this.vehicleType,
    this.isFinished = false,
    this.notes,
    this.price = 0,
    this.receiptPath,
    this.latitude,
    this.longitude,
    this.address,
  });
}