// IoT Data Models
class ParkingSpotStatus {
  final String spotId;
  final String status; // 'available', 'occupied', 'reserved'
  final String sensorId;
  final DateTime lastUpdated;
  final String? vehicleNumber;

  ParkingSpotStatus({
    required this.spotId,
    required this.status,
    required this.sensorId,
    required this.lastUpdated,
    this.vehicleNumber,
  });

  factory ParkingSpotStatus.fromMap(Map<dynamic, dynamic> data) {
    return ParkingSpotStatus(
      spotId: data['spotId'] ?? '',
      status: data['status'] ?? 'available',
      sensorId: data['sensor_id'] ?? '',
      lastUpdated: DateTime.fromMillisecondsSinceEpoch(
        data['last_updated'] ?? 0,
      ),
      vehicleNumber: data['vehicle_number'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'status': status,
      'sensor_id': sensorId,
      'last_updated': lastUpdated.millisecondsSinceEpoch,
      'vehicle_number': vehicleNumber,
    };
  }
}

class SensorStatus {
  final String sensorId;
  final String status; // 'active', 'inactive', 'error'
  final int batteryLevel;
  final DateTime lastSeen;

  SensorStatus({
    required this.sensorId,
    required this.status,
    required this.batteryLevel,
    required this.lastSeen,
  });

  factory SensorStatus.fromMap(Map<dynamic, dynamic> data) {
    return SensorStatus(
      sensorId: data['sensorId'] ?? '',
      status: data['status'] ?? 'inactive',
      batteryLevel: data['battery_level'] ?? 0,
      lastSeen: DateTime.fromMillisecondsSinceEpoch(data['last_seen'] ?? 0),
    );
  }
}
