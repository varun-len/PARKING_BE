import 'package:firebase_database/firebase_database.dart';
import 'package:parking_user/Model/IOTdatamodel.dart';

class IoTService {
  final DatabaseReference _database = FirebaseDatabase.instance.ref();

  // Stream for real-time spot status updates
  Stream<Map<String, ParkingSpotStatus>> getParkingSpotStatusStream(
    String city,
    String parkingId,
  ) {
    return _database
        .child('parking_spots')
        .child(city.toLowerCase().replaceAll(' ', '_'))
        .child(parkingId)
        .child('spots')
        .onValue
        .map((event) {
          final Map<String, ParkingSpotStatus> spots = {};
          if (event.snapshot.value != null) {
            final Map<dynamic, dynamic> data =
                event.snapshot.value as Map<dynamic, dynamic>;
            data.forEach((spotId, spotData) {
              spots[spotId] = ParkingSpotStatus.fromMap({
                'spotId': spotId,
                ...spotData,
              });
            });
          }
          return spots;
        });
  }

  // Update spot status from IoT device
  // In IoTService class
  Future<void> updateSpotStatus({
    required String city,
    required String parkingId,
    required String spotId,
    required String status,
    required String sensorId,
    String? vehicleNumber,
  }) async {
    await _database
        .child('parking_spots')
        .child(city.toLowerCase().replaceAll(' ', '_'))
        .child(parkingId)
        .child('spots')
        .child(spotId)
        .update({
          'status': status,
          'sensor_id': sensorId,
          'last_updated': DateTime.now().millisecondsSinceEpoch,
          'vehicle_number': vehicleNumber,
        });
  }

  // Get current spot status
  Future<ParkingSpotStatus?> getSpotStatus({
    required String city,
    required String parkingId,
    required String spotId,
  }) async {
    final snapshot =
        await _database
            .child('parking_spots')
            .child(city.toLowerCase().replaceAll(' ', '_'))
            .child(parkingId)
            .child('spots')
            .child(spotId)
            .get();

    if (snapshot.exists) {
      return ParkingSpotStatus.fromMap({
        'spotId': spotId,
        ...snapshot.value as Map<dynamic, dynamic>,
      });
    }
    return null;
  }

  // Update sensor status
  Future<void> updateSensorStatus({
    required String sensorId,
    required String status,
    required int batteryLevel,
  }) async {
    await _database.child('sensor_data').child(sensorId).update({
      'status': status,
      'battery_level': batteryLevel,
      'last_seen': DateTime.now().millisecondsSinceEpoch,
    });
  }

  // Initialize parking spot in Realtime Database
  Future<void> initializeParkingSpots({
    required String city,
    required String parkingId,
    required int totalSpots,
    required List<String> sensorIds,
  }) async {
    final spotsRef = _database
        .child('parking_spots')
        .child(city.toLowerCase().replaceAll(' ', '_'))
        .child(parkingId)
        .child('spots');

    for (int i = 0; i < totalSpots; i++) {
      final spotId = 'SP${(i + 1).toString().padLeft(3, '0')}';
      final sensorId = i < sensorIds.length ? sensorIds[i] : 'sensor_${i + 1}';

      await spotsRef.child(spotId).set({
        'status': 'available',
        'sensor_id': sensorId,
        'last_updated': DateTime.now().millisecondsSinceEpoch,
        'vehicle_number': null,
      });
    }
  }
}
