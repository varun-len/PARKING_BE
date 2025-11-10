import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:parking_user/Model/Listed_parking_Model.dart';
import 'package:parking_user/dashboard_screen.dart';

// Enhanced IoT Data Models with Sensor Data
class ParkingSpotStatus {
  final String spotId;
  final String status; // 'available', 'occupied', 'reserved'
  final String sensorId;
  final DateTime lastUpdated;
  final String? vehicleNumber;
  final double? distance; // Distance in cm from sensor
  final bool? objectDetected; // True if object is near
  final int signalStrength; // RSSI value for signal quality

  ParkingSpotStatus({
    required this.spotId,
    required this.status,
    required this.sensorId,
    required this.lastUpdated,
    this.vehicleNumber,
    this.distance,
    this.objectDetected,
    this.signalStrength = 0,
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
      distance: (data['distance'] ?? 0.0).toDouble(),
      objectDetected: data['object_detected'] ?? false,
      signalStrength: data['signal_strength'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'status': status,
      'sensor_id': sensorId,
      'last_updated': lastUpdated.millisecondsSinceEpoch,
      'vehicle_number': vehicleNumber,
      'distance': distance,
      'object_detected': objectDetected,
      'signal_strength': signalStrength,
    };
  }
}

class SensorStatus {
  final String sensorId;
  final String status; // 'active', 'inactive', 'error'
  final int batteryLevel;
  final DateTime lastSeen;
  final double temperature;
  final double humidity;

  SensorStatus({
    required this.sensorId,
    required this.status,
    required this.batteryLevel,
    required this.lastSeen,
    this.temperature = 0.0,
    this.humidity = 0.0,
  });

  factory SensorStatus.fromMap(Map<dynamic, dynamic> data) {
    return SensorStatus(
      sensorId: data['sensorId'] ?? '',
      status: data['status'] ?? 'inactive',
      batteryLevel: data['battery_level'] ?? 0,
      lastSeen: DateTime.fromMillisecondsSinceEpoch(data['last_seen'] ?? 0),
      temperature: (data['temperature'] ?? 0.0).toDouble(),
      humidity: (data['humidity'] ?? 0.0).toDouble(),
    );
  }
}

// Enhanced IoT Service with Object Detection
class IoTService {
  final DatabaseReference _database = FirebaseDatabase.instance.ref();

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

  // Enhanced update with object detection
  Future<void> updateSpotStatus({
    required String city,
    required String parkingId,
    required String spotId,
    required String status,
    required String sensorId,
    String? vehicleNumber,
    double? distance,
    bool? objectDetected,
    int? signalStrength,
  }) async {
    try {
      final sanitizedCity = city.toLowerCase().replaceAll(' ', '_');
      final path = 'parking_spots/$sanitizedCity/$parkingId/spots/$spotId';

      final updateData = {
        'status': status,
        'sensor_id': sensorId,
        'last_updated': DateTime.now().millisecondsSinceEpoch,
        'vehicle_number': vehicleNumber,
        if (distance != null) 'distance': distance,
        if (objectDetected != null) 'object_detected': objectDetected,
        if (signalStrength != null) 'signal_strength': signalStrength,
      };

      await _database.child(path).update(updateData);
    } catch (e) {
      throw Exception('Failed to update spot status in IoT system: $e');
    }
  }

  // Simulate sensor reading (for ultrasonic/IR sensors)
  Future<void> simulateObjectDetection({
    required String city,
    required String parkingId,
    required String spotId,
    required String sensorId,
    required double distance, // in cm
  }) async {
    try {
      // Object detected if distance < 200cm (2 meters)
      final bool objectDetected = distance < 200.0;
      final String status = objectDetected ? 'occupied' : 'available';

      await updateSpotStatus(
        city: city,
        parkingId: parkingId,
        spotId: spotId,
        status: status,
        sensorId: sensorId,
        distance: distance,
        objectDetected: objectDetected,
        signalStrength: -50, // Good signal strength
      );

      print(
        '🎯 Sensor $sensorId: Object ${objectDetected ? 'detected' : 'cleared'} at ${distance.toStringAsFixed(1)}cm',
      );
    } catch (e) {
      print('❌ Error simulating object detection: $e');
    }
  }

  // Get sensor data stream for specific spot
  Stream<ParkingSpotStatus?> getSpotSensorStream({
    required String city,
    required String parkingId,
    required String spotId,
  }) {
    final sanitizedCity = city.toLowerCase().replaceAll(' ', '_');
    return _database
        .child('parking_spots')
        .child(sanitizedCity)
        .child(parkingId)
        .child('spots')
        .child(spotId)
        .onValue
        .map((event) {
          if (event.snapshot.value != null) {
            final data = event.snapshot.value as Map<dynamic, dynamic>;
            return ParkingSpotStatus.fromMap({'spotId': spotId, ...data});
          }
          return null;
        });
  }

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

  // Initialize parking spots with sensor data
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
        'distance': 0.0,
        'object_detected': false,
        'signal_strength': -60,
      });
    }
  }
}

// Enhanced Parking Detail Screen with IoT Features
class ParkingDetailScreen extends StatefulWidget {
  final ListedParking parking;
  final String userId;

  const ParkingDetailScreen({
    super.key,
    required this.parking,
    required this.userId,
  });

  @override
  State<ParkingDetailScreen> createState() => _ParkingDetailScreenState();
}

class _ParkingDetailScreenState extends State<ParkingDetailScreen>
    with SingleTickerProviderStateMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final IoTService _iotService = IoTService();
  List<String> _reservedSpots = [];
  bool _isLoading = true;
  int _selectedHours = 1;
  String? _selectedVehicle;
  List<Vehicle> _userVehicles = [];

  // Real-time data
  Map<String, ParkingSpotStatus> _realTimeSpotStatus = {};
  StreamSubscription? _spotStatusSubscription;

  // Animation for blinking effect
  late AnimationController _blinkController;
  late Animation<double> _blinkAnimation;

  // Track recently occupied spots for blinking
  final Map<String, DateTime> _recentOccupations = {};

  @override
  void initState() {
    super.initState();

    // Initialize blink animation
    _blinkController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _blinkAnimation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _blinkController, curve: Curves.easeInOut),
    );

    _blinkController.repeat(reverse: true);

    _loadParkingDetails();
    _loadUserVehicles();
    _startRealTimeUpdates();

    // Start sensor simulation for demo
    _startSensorSimulation();
  }

  @override
  void dispose() {
    _spotStatusSubscription?.cancel();
    _blinkController.dispose();
    super.dispose();
  }

  void _startRealTimeUpdates() {
    _spotStatusSubscription = _iotService
        .getParkingSpotStatusStream(widget.parking.city, widget.parking.id)
        .listen((spotStatus) {
          if (mounted) {
            setState(() {
              // Check for status changes to trigger blinking
              _checkForStatusChanges(spotStatus);
              _realTimeSpotStatus = spotStatus;
            });
          }
        });
  }

  void _checkForStatusChanges(Map<String, ParkingSpotStatus> newStatus) {
    for (final entry in newStatus.entries) {
      final spotId = entry.key;
      final newSpotStatus = entry.value;
      final oldSpotStatus = _realTimeSpotStatus[spotId];

      // If status changed to occupied, mark for blinking
      if (oldSpotStatus?.status != 'occupied' &&
          newSpotStatus.status == 'occupied') {
        _recentOccupations[spotId] = DateTime.now();
        print('🚗 Spot $spotId just became occupied - starting blink effect');
      }

      // Remove from recent occupations if status changes from occupied
      if (oldSpotStatus?.status == 'occupied' &&
          newSpotStatus.status != 'occupied') {
        _recentOccupations.remove(spotId);
      }
    }

    // Clean up old occupations (older than 10 seconds)
    final now = DateTime.now();
    _recentOccupations.removeWhere((spotId, timestamp) {
      return now.difference(timestamp).inSeconds > 10;
    });
  }

  // Simulate sensor data for demo purposes
  void _startSensorSimulation() {
    // Simulate random sensor updates every 3 seconds
    Timer.periodic(const Duration(seconds: 3), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      final allSpots = List.generate(
        widget.parking.totalSpots,
        (index) => 'SP${(index + 1).toString().padLeft(3, '0')}',
      );

      // Randomly update 1-2 spots
      final random = Random();
      final spotsToUpdate = random.nextInt(2) + 1;

      for (int i = 0; i < spotsToUpdate; i++) {
        final spotIndex = random.nextInt(widget.parking.totalSpots);
        final spotId = allSpots[spotIndex];
        final sensorId = 'sensor_${spotIndex + 1}';

        // Simulate distance reading (0-500cm)
        final distance = random.nextDouble() * 500;

        _iotService.simulateObjectDetection(
          city: widget.parking.city,
          parkingId: widget.parking.id,
          spotId: spotId,
          sensorId: sensorId,
          distance: distance,
        );
      }
    });
  }

  Future<void> _loadParkingDetails() async {
    try {
      final doc =
          await _firestore
              .collection('cities')
              .doc(widget.parking.city.toLowerCase().replaceAll(' ', '_'))
              .collection('parkings')
              .doc(widget.parking.id)
              .get();

      if (doc.exists) {
        final data = doc.data();
        setState(() {
          _reservedSpots = List<String>.from(data?['reservedSpots'] ?? []);
        });
      }
    } catch (e) {
      print('Error loading parking details: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadUserVehicles() async {
    try {
      final snapshot =
          await _firestore
              .collection('users')
              .doc(widget.userId)
              .collection('vehicles')
              .get();

      setState(() {
        _userVehicles =
            snapshot.docs.map((doc) {
              final data = doc.data();
              return Vehicle(
                id: doc.id,
                name: data['name'] ?? '',
                type: data['type'] ?? '',
                licensePlate: data['licensePlate'] ?? '',
                image: data['image'] ?? '🚗',
                isDefault: data['isDefault'] ?? false,
              );
            }).toList();

        if (_userVehicles.isNotEmpty) {
          _selectedVehicle =
              _userVehicles
                  .firstWhere(
                    (v) => v.isDefault,
                    orElse: () => _userVehicles.first,
                  )
                  .name;
        }
      });
    } catch (e) {
      print('Error loading user vehicles: $e');
    }
  }

  Future<void> _reserveSpot(String spotId) async {
    try {
      final sanitizedCity = widget.parking.city.toLowerCase().replaceAll(
        ' ',
        '_',
      );
      final totalPrice = widget.parking.pricePerHour * _selectedHours;
      final endTime = DateTime.now().add(Duration(hours: _selectedHours));

      // Update Firestore
      await _firestore
          .collection('cities')
          .doc(sanitizedCity)
          .collection('parkings')
          .doc(widget.parking.id)
          .update({
            'reservedSpots': FieldValue.arrayUnion([spotId]),
            'spotsAvailable': FieldValue.increment(-1),
          });

      // Update Realtime Database
      await _iotService.updateSpotStatus(
        city: widget.parking.city,
        parkingId: widget.parking.id,
        spotId: spotId,
        status: 'reserved',
        sensorId: _realTimeSpotStatus[spotId]?.sensorId ?? 'manual_reservation',
        vehicleNumber: _selectedVehicle ?? 'Reserved Vehicle',
      );

      // Create rental record
      await _firestore
          .collection('users')
          .doc(widget.userId)
          .collection('rentedParkings')
          .add({
            'spotName': widget.parking.name,
            'spotId': spotId,
            'parkingId': widget.parking.id,
            'vehicle': _selectedVehicle ?? 'Unknown Vehicle',
            'startTime': Timestamp.fromDate(DateTime.now()),
            'endTime': Timestamp.fromDate(endTime),
            'totalPrice': totalPrice,
            'status': 'Active',
            'city': widget.parking.city,
            'address': widget.parking.address,
            'pricePerHour': widget.parking.pricePerHour,
            'durationHours': _selectedHours,
            'createdAt': FieldValue.serverTimestamp(),
          });

      // Update local state
      if (mounted) {
        setState(() {
          _reservedSpots.add(spotId);
        });
      }

      _showSnackBar(
        '✅ Spot $spotId reserved successfully for ${_selectedHours} hour${_selectedHours > 1 ? 's' : ''}! Total: ₹${totalPrice.toStringAsFixed(2)}',
      );

      // Schedule automatic release
      _scheduleSpotRelease(spotId, endTime);

      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      _showSnackBar('❌ Error reserving spot: ${e.toString()}', isError: true);
      await _rollbackReservation(spotId);
    }
  }

  void _scheduleSpotRelease(String spotId, DateTime endTime) {
    final durationUntilEnd = endTime.difference(DateTime.now());
    if (durationUntilEnd.inSeconds > 0) {
      Future.delayed(durationUntilEnd, () async {
        try {
          await _releaseReservedSpot(spotId);
        } catch (e) {
          print('❌ Error in automatic spot release: $e');
        }
      });
    }
  }

  Future<void> _releaseReservedSpot(String spotId) async {
    try {
      final sanitizedCity = widget.parking.city.toLowerCase().replaceAll(
        ' ',
        '_',
      );

      await _firestore
          .collection('cities')
          .doc(sanitizedCity)
          .collection('parkings')
          .doc(widget.parking.id)
          .update({
            'reservedSpots': FieldValue.arrayRemove([spotId]),
            'spotsAvailable': FieldValue.increment(1),
          });

      await _iotService.updateSpotStatus(
        city: widget.parking.city,
        parkingId: widget.parking.id,
        spotId: spotId,
        status: 'available',
        sensorId: _realTimeSpotStatus[spotId]?.sensorId ?? 'manual_release',
        vehicleNumber: null,
      );

      if (mounted) {
        setState(() {
          _reservedSpots.remove(spotId);
        });
      }
    } catch (e) {
      print('❌ Error releasing spot $spotId: $e');
    }
  }

  Future<void> _rollbackReservation(String spotId) async {
    try {
      final sanitizedCity = widget.parking.city.toLowerCase().replaceAll(
        ' ',
        '_',
      );

      await _firestore
          .collection('cities')
          .doc(sanitizedCity)
          .collection('parkings')
          .doc(widget.parking.id)
          .update({
            'reservedSpots': FieldValue.arrayRemove([spotId]),
            'spotsAvailable': FieldValue.increment(1),
          });

      await _iotService.updateSpotStatus(
        city: widget.parking.city,
        parkingId: widget.parking.id,
        spotId: spotId,
        status: 'available',
        sensorId: _realTimeSpotStatus[spotId]?.sensorId ?? 'rollback',
        vehicleNumber: null,
      );
    } catch (rollbackError) {
      print('❌ Error during rollback: $rollbackError');
    }
  }

  List<String> _getAvailableSpotIds() {
    final allSpots = List.generate(
      widget.parking.totalSpots,
      (index) => 'SP${(index + 1).toString().padLeft(3, '0')}',
    );

    return allSpots.where((spotId) {
      final isNotReserved = !_reservedSpots.contains(spotId);
      final realTimeStatus = _realTimeSpotStatus[spotId];
      final isAvailableBySensor = realTimeStatus?.status == 'available';
      return isNotReserved && (realTimeStatus == null || isAvailableBySensor);
    }).toList();
  }

  List<String> _getOccupiedSpotIds() {
    return _realTimeSpotStatus.entries
        .where((entry) => entry.value.status == 'occupied')
        .map((entry) => entry.key)
        .toList();
  }

  List<String> _getReservedSpotIds() {
    return _reservedSpots;
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _showReservationDialog(String spotId) {
    showDialog(
      context: context,
      builder:
          (context) => StatefulBuilder(
            builder: (context, setState) {
              final totalPrice = widget.parking.pricePerHour * _selectedHours;

              return Dialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header
                        Center(
                          child: Text(
                            'Reserve Parking Spot',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue.shade800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Selected Spot
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.green.shade200),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.local_parking,
                                color: Colors.green.shade700,
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Selected Spot: $spotId',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green.shade700,
                                    ),
                                  ),
                                  Text(
                                    widget.parking.name,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Duration Selection
                        Text(
                          'Select Duration',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 50,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children:
                                [1, 2, 3, 4, 6, 8, 12, 24].map((hours) {
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      label: Text('$hours h'),
                                      selected: _selectedHours == hours,
                                      onSelected: (selected) {
                                        setState(() {
                                          _selectedHours = hours;
                                        });
                                      },
                                      selectedColor: Colors.blue.shade100,
                                      labelStyle: TextStyle(
                                        color:
                                            _selectedHours == hours
                                                ? Colors.blue.shade800
                                                : Colors.grey.shade700,
                                        fontWeight:
                                            _selectedHours == hours
                                                ? FontWeight.bold
                                                : FontWeight.normal,
                                      ),
                                    ),
                                  );
                                }).toList(),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Vehicle Selection
                        if (_userVehicles.isNotEmpty) ...[
                          Text(
                            'Select Vehicle',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade800,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade300),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: DropdownButton<String>(
                              value: _selectedVehicle,
                              isExpanded: true,
                              underline: const SizedBox(),
                              items:
                                  _userVehicles.map((vehicle) {
                                    return DropdownMenuItem(
                                      value: vehicle.name,
                                      child: Row(
                                        children: [
                                          Text(vehicle.image),
                                          const SizedBox(width: 12),
                                          Text(vehicle.name),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                              onChanged: (value) {
                                setState(() {
                                  _selectedVehicle = value;
                                });
                              },
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],

                        // Price Summary
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '${_selectedHours} hour${_selectedHours > 1 ? 's' : ''} × ₹${widget.parking.pricePerHour}/h',
                                    style: TextStyle(
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                  Text(
                                    '₹${(widget.parking.pricePerHour * _selectedHours).toStringAsFixed(2)}',
                                    style: TextStyle(
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              const Divider(),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Total Amount',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.grey.shade800,
                                    ),
                                  ),
                                  Text(
                                    '₹${totalPrice.toStringAsFixed(2)}',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Action Buttons
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => Navigator.pop(context),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text(
                                  'Cancel',
                                  style: TextStyle(fontSize: 16),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () {
                                  _reserveSpot(spotId);
                                  Navigator.pop(context);
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text(
                                  'Confirm & Pay',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final availableSpots = _getAvailableSpotIds();
    final reservedSpots = _getReservedSpotIds();
    final occupiedSpots = _getOccupiedSpotIds();

    return Scaffold(
      backgroundColor: const Color(0xFF0F1B3A),
      appBar: AppBar(
        title: Text(widget.parking.name),
        backgroundColor: const Color(0xFF1A4D7A),
        elevation: 0,
      ),
      body:
          _isLoading
              ? _buildLoadingIndicator()
              : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Card
                    _buildHeaderCard(),
                    const SizedBox(height: 16),

                    // Quick Stats
                    _buildQuickStatsCard(
                      availableSpots,
                      reservedSpots,
                      occupiedSpots,
                    ),
                    const SizedBox(height: 16),

                    // Enhanced Parking Layout
                    _buildEnhancedParkingLayout(
                      availableSpots,
                      reservedSpots,
                      occupiedSpots,
                    ),
                    const SizedBox(height: 16),

                    // Action Button
                    if (availableSpots.isNotEmpty &&
                        widget.parking.userId != widget.userId)
                      _buildReserveButton(),

                    if (availableSpots.isEmpty) _buildFullyBookedCard(),
                  ],
                ),
              ),
    );
  }

  Widget _buildLoadingIndicator() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Colors.blue.shade300),
          ),
          const SizedBox(height: 20),
          Text(
            'Loading parking details...',
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderCard() {
    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.blue.shade800, Colors.purple.shade800],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.parking.name,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.parking.address,
              style: TextStyle(
                color: Colors.white.withOpacity(0.9),
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color:
                        widget.parking.status == 'Active'
                            ? Colors.green.shade800
                            : Colors.orange.shade800,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    widget.parking.status,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  '₹${widget.parking.pricePerHour.toStringAsFixed(2)}/hour',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickStatsCard(
    List<String> availableSpots,
    List<String> reservedSpots,
    List<String> occupiedSpots,
  ) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildStatItem(
              'Total',
              widget.parking.totalSpots.toString(),
              Icons.local_parking,
              Colors.blue,
            ),
            _buildStatItem(
              'Available',
              availableSpots.length.toString(),
              Icons.check_circle,
              Colors.green,
            ),
            _buildStatItem(
              'Occupied',
              occupiedSpots.length.toString(),
              Icons.block,
              Colors.red,
            ),
            _buildStatItem(
              'Reserved',
              reservedSpots.length.toString(),
              Icons.bookmark,
              Colors.orange,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  // Enhanced Parking Layout with Blinking Feature and Proper Sizing
  Widget _buildEnhancedParkingLayout(
    List<String> availableSpots,
    List<String> reservedSpots,
    List<String> occupiedSpots,
  ) {
    final allSpots = List.generate(
      widget.parking.totalSpots,
      (index) => 'SP${(index + 1).toString().padLeft(3, '0')}',
    );

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'Parking Layout',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                // Real-time IoT status
                _buildIoTStatusIndicator(),
              ],
            ),
            const SizedBox(height: 16),

            // Enhanced Legend with Sensor Info
            _buildEnhancedLegend(),
            const SizedBox(height: 16),

            // Sensor Status Summary
            _buildSensorStatusSummary(),
            const SizedBox(height: 16),

            // FIXED: Properly sized Parking Spots Grid
            _buildParkingGrid(
              allSpots,
              availableSpots,
              reservedSpots,
              occupiedSpots,
            ),
          ],
        ),
      ),
    );
  }

  // FIXED: Proper grid implementation to prevent RenderFlow errors
  Widget _buildParkingGrid(
    List<String> allSpots,
    List<String> availableSpots,
    List<String> reservedSpots,
    List<String> occupiedSpots,
  ) {
    final crossAxisCount = _getOptimalColumnCount(widget.parking.totalSpots);
    final itemHeight = 80.0; // Fixed height for each spot
    final totalHeight =
        (allSpots.length / crossAxisCount).ceil() * (itemHeight + 8);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: totalHeight,
        minHeight: itemHeight,
      ),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: 0.8, // Fixed aspect ratio
        ),
        itemCount: allSpots.length,
        itemBuilder: (context, index) {
          final spotId = allSpots[index];
          return _buildEnhancedParkingSpotItem(
            spotId,
            availableSpots,
            reservedSpots,
            occupiedSpots,
          );
        },
      ),
    );
  }

  Widget _buildIoTStatusIndicator() {
    final activeSensors = _realTimeSpotStatus.length;
    final totalSensors = widget.parking.totalSpots;
    final isFullyConnected = activeSensors == totalSensors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isFullyConnected ? Colors.green : Colors.orange,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.sensors, size: 12, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            '$activeSensors/$totalSensors',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnhancedLegend() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildLegendItem('Available', Colors.green, Icons.check_circle),
              _buildLegendItem('Occupied', Colors.red, Icons.block),
              _buildLegendItem('Reserved', Colors.orange, Icons.bookmark),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: Colors.blue,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'Blinking: Recently Occupied',
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.blue.shade700,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String text, Color color, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: 6),
        Text(
          text,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildSensorStatusSummary() {
    final activeSensors = _realTimeSpotStatus.length;
    final totalSensors = widget.parking.totalSpots;
    final occupiedCount = _getOccupiedSpotIds().length;
    final availableCount = _getAvailableSpotIds().length;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildSensorStat(
            'Sensors',
            '$activeSensors/$totalSensors',
            activeSensors == totalSensors ? Colors.green : Colors.orange,
          ),
          _buildSensorStat('Occupied', '$occupiedCount', Colors.red),
          _buildSensorStat('Available', '$availableCount', Colors.green),
        ],
      ),
    );
  }

  Widget _buildSensorStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
      ],
    );
  }

  Widget _buildEnhancedParkingSpotItem(
    String spotId,
    List<String> availableSpots,
    List<String> reservedSpots,
    List<String> occupiedSpots,
  ) {
    final isAvailable = availableSpots.contains(spotId);
    final isReserved = reservedSpots.contains(spotId);
    final isOccupied = occupiedSpots.contains(spotId);
    final realTimeStatus = _realTimeSpotStatus[spotId];
    final isRecentlyOccupied = _recentOccupations.containsKey(spotId);

    Color backgroundColor;
    Color borderColor;
    IconData icon;
    String statusText;

    if (isOccupied) {
      backgroundColor = Colors.red.shade50;
      borderColor = Colors.red;
      icon = Icons.block;
      statusText = 'Occupied';
    } else if (isReserved) {
      backgroundColor = Colors.orange.shade50;
      borderColor = Colors.orange;
      icon = Icons.bookmark;
      statusText = 'Reserved';
    } else if (isAvailable) {
      backgroundColor = Colors.green.shade50;
      borderColor = Colors.green;
      icon = Icons.local_parking;
      statusText = 'Available';
    } else {
      backgroundColor = Colors.grey.shade200;
      borderColor = Colors.grey;
      icon = Icons.help_outline;
      statusText = 'Unknown';
    }

    // Add sensor data to tooltip
    final sensorInfo =
        realTimeStatus != null
            ? '\nSensor: ${realTimeStatus.sensorId}'
                '\nDistance: ${realTimeStatus.distance?.toStringAsFixed(1) ?? 'N/A'}cm'
                '\nSignal: ${realTimeStatus.signalStrength}dBm'
            : '\nSensor: Offline';

    return GestureDetector(
      onTap: isAvailable ? () => _showReservationDialog(spotId) : null,
      child: Tooltip(
        message: 'Spot $spotId - $statusText$sensorInfo',
        child: AnimatedBuilder(
          animation: _blinkAnimation,
          builder: (context, child) {
            double opacity = 1.0;
            if (isRecentlyOccupied) {
              opacity = _blinkAnimation.value;
            }

            return Container(
              height: 80, // Fixed height
              decoration: BoxDecoration(
                color: backgroundColor,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isRecentlyOccupied ? Colors.blue : borderColor,
                  width: isRecentlyOccupied ? 3 : 2,
                ),
                boxShadow: [
                  if (isAvailable)
                    BoxShadow(
                      color: Colors.green.withOpacity(0.3),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  if (isRecentlyOccupied)
                    BoxShadow(
                      color: Colors.blue.withOpacity(0.5),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                ],
              ),
              child: Opacity(
                opacity: opacity,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Sensor status indicator
                    if (realTimeStatus != null)
                      Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.only(bottom: 2),
                        decoration: BoxDecoration(
                          color: _getSensorStatusColor(realTimeStatus),
                          shape: BoxShape.circle,
                        ),
                      ),

                    Icon(icon, size: 20, color: borderColor),
                    const SizedBox(height: 4),
                    Text(
                      spotId.replaceAll('SP', ''),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: borderColor,
                      ),
                    ),
                    if (isAvailable) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Tap to reserve',
                        style: TextStyle(fontSize: 8, color: borderColor),
                      ),
                    ],
                    if (isRecentlyOccupied) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Just Occupied!',
                        style: TextStyle(
                          fontSize: 8,
                          color: Colors.blue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Color _getSensorStatusColor(ParkingSpotStatus status) {
    if (status.objectDetected == true) {
      return Colors.red;
    } else if (status.signalStrength > -70) {
      return Colors.green;
    } else if (status.signalStrength > -85) {
      return Colors.orange;
    } else {
      return Colors.grey;
    }
  }

  int _getOptimalColumnCount(int totalSpots) {
    if (totalSpots <= 10) return 5;
    if (totalSpots <= 20) return 6;
    if (totalSpots <= 30) return 7;
    return 8;
  }

  Widget _buildReserveButton() {
    final availableSpots = _getAvailableSpotIds();
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () {
          if (availableSpots.isNotEmpty) {
            _showReservationDialog(availableSpots.first);
          }
        },
        icon: const Icon(Icons.local_parking, size: 24),
        label: const Text(
          'Reserve Available Spot',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.green,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 4,
        ),
      ),
    );
  }

  Widget _buildFullyBookedCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      color: Colors.orange.shade50,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.orange.shade800),
            const SizedBox(height: 12),
            const Text(
              'Fully Booked',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.orange,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'All spots are currently reserved or occupied. Please check back later.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.orange.shade700),
            ),
          ],
        ),
      ),
    );
  }
}

// Helper class for random number generation
class Random {
  final _random = math.Random();

  int nextInt(int max) => _random.nextInt(max);
  double nextDouble() => _random.nextDouble();
}
