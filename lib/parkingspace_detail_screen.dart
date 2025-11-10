import 'dart:async';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:parking_user/dashboard_screen.dart';

class ParkingSpaceDetailScreen extends StatefulWidget {
  final RentedParking rental;
  final String userId;

  const ParkingSpaceDetailScreen({
    super.key,
    required this.rental,
    required this.userId,
  });

  @override
  State<ParkingSpaceDetailScreen> createState() =>
      _ParkingSpaceDetailScreenState();
}

class _ParkingSpaceDetailScreenState extends State<ParkingSpaceDetailScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final DatabaseReference _database = FirebaseDatabase.instance.ref();

  bool _isOccupied = false;
  Duration _timeLeft = Duration.zero;
  Duration _overtime = Duration.zero;
  double _penaltyAmount = 0.0;
  bool _isLoading = true;
  StreamSubscription? _sensorSubscription;
  Timer? _timer;

  // Penalty rates
  final double _penaltyRatePerMinute = 10.0; // ₹10 per minute overtime
  final double _basePenalty = 50.0; // ₹50 base penalty

  @override
  void initState() {
    super.initState();
    _initializeData();
    _startTimer();
    _startSensorListener();
  }

  @override
  void dispose() {
    _sensorSubscription?.cancel();
    _timer?.cancel();
    super.dispose();
  }

  void _initializeData() {
    _calculateTimeLeft();
    _checkOccupancyStatus();
    setState(() {
      _isLoading = false;
    });
  }

  void _calculateTimeLeft() {
    final now = DateTime.now();
    final endTime = widget.rental.endTime;

    if (now.isBefore(endTime)) {
      _timeLeft = endTime.difference(now);
      _overtime = Duration.zero;
    } else {
      _timeLeft = Duration.zero;
      _overtime = now.difference(endTime);
      _calculatePenalty();
    }
  }

  void _calculatePenalty() {
    final overtimeMinutes = _overtime.inMinutes;
    _penaltyAmount = _basePenalty + (overtimeMinutes * _penaltyRatePerMinute);
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _calculateTimeLeft();
        });
      }
    });
  }

  void _startSensorListener() {
    final parkingPath =
        '/parking_spots/${widget.rental.spotName.toLowerCase().replaceAll(' ', '_')}/spots/${widget.rental.spotId}';

    _sensorSubscription = _database.child(parkingPath).onValue.listen((event) {
      if (event.snapshot.value != null) {
        final data = event.snapshot.value as Map<dynamic, dynamic>;
        final status = data['status']?.toString() ?? 'available';

        if (mounted) {
          setState(() {
            _isOccupied = status == 'occupied';
          });
        }
      }
    });
  }

  void _checkOccupancyStatus() async {
    try {
      final parkingPath =
          '/parking_spots/${widget.rental.spotName.toLowerCase().replaceAll(' ', '_')}/spots/${widget.rental.spotId}';
      final snapshot = await _database.child(parkingPath).get();

      if (snapshot.exists && mounted) {
        final data = snapshot.value as Map<dynamic, dynamic>;
        final status = data['status']?.toString() ?? 'available';
        setState(() {
          _isOccupied = status == 'occupied';
        });
      }
    } catch (e) {
      print('Error checking occupancy: $e');
    }
  }

  void _extendParking() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Extend Parking'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('How much longer would you like to park?'),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children:
                      [1, 2, 3, 4].map((hours) {
                        return ElevatedButton(
                          onPressed: () => _confirmExtension(hours),
                          child: Text('$hours h'),
                        );
                      }).toList(),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ],
          ),
    );
  }

  void _confirmExtension(int hours) {
    Navigator.pop(context);

    final newEndTime = widget.rental.endTime.add(Duration(hours: hours));
    final extensionCost = hours * widget.rental.totalPrice;

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Confirm Extension'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Extend parking by $hours hours?'),
                const SizedBox(height: 10),
                Text('Additional cost: ₹${extensionCost.toStringAsFixed(2)}'),
                Text('New end time: ${_formatDateTime(newEndTime)}'),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => _processExtension(newEndTime, extensionCost),
                child: const Text('Confirm'),
              ),
            ],
          ),
    );
  }

  void _processExtension(DateTime newEndTime, double cost) async {
    try {
      // Update rental record
      await _firestore
          .collection('users')
          .doc(widget.userId)
          .collection('rentedParkings')
          .doc(widget.rental.id)
          .update({
            'endTime': Timestamp.fromDate(newEndTime),
            'totalPrice': widget.rental.totalPrice + cost,
          });

      // Add to history
      await _firestore
          .collection('users')
          .doc(widget.userId)
          .collection('history')
          .add({
            'title': 'Parking Extension - ${widget.rental.spotName}',
            'description':
                'Extended parking by ${newEndTime.difference(widget.rental.endTime).inHours} hours',
            'amount': -cost,
            'date': Timestamp.fromDate(DateTime.now()),
            'type': 'extension',
            'createdAt': FieldValue.serverTimestamp(),
          });

      Navigator.pop(context);
      _showSnackBar('Parking extended successfully!');
    } catch (e) {
      _showSnackBar('Error extending parking: ${e.toString()}', isError: true);
    }
  }

  void _payPenalty() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Pay Penalty'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.warning_amber, size: 60, color: Colors.orange),
                const SizedBox(height: 16),
                Text(
                  'Overtime Penalty',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange.shade800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Overtime: ${_overtime.inHours}h ${_overtime.inMinutes.remainder(60)}m',
                ),
                Text('Penalty Amount: ₹${_penaltyAmount.toStringAsFixed(2)}'),
                const SizedBox(height: 16),
                const Text(
                  'Please pay the penalty to avoid additional charges.',
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Later'),
              ),
              ElevatedButton(
                onPressed: _processPenaltyPayment,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                child: const Text('Pay Now'),
              ),
            ],
          ),
    );
  }

  void _processPenaltyPayment() async {
    try {
      // Add penalty payment to history
      await _firestore
          .collection('users')
          .doc(widget.userId)
          .collection('history')
          .add({
            'title': 'Penalty Payment - ${widget.rental.spotName}',
            'description':
                'Overtime penalty for ${_overtime.inHours}h ${_overtime.inMinutes.remainder(60)}m overtime',
            'amount': -_penaltyAmount,
            'date': Timestamp.fromDate(DateTime.now()),
            'type': 'penalty',
            'createdAt': FieldValue.serverTimestamp(),
          });

      // Update rental status if needed
      await _firestore
          .collection('users')
          .doc(widget.userId)
          .collection('rentedParkings')
          .doc(widget.rental.id)
          .update({'status': 'Completed', 'penaltyPaid': true});

      Navigator.pop(context);
      _showSnackBar('Penalty paid successfully!');
    } catch (e) {
      _showSnackBar('Error processing payment: ${e.toString()}', isError: true);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  String _formatDateTime(DateTime date) {
    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    return '${hours}h ${minutes}m';
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.blue.shade300),
              ),
              const SizedBox(height: 20),
              const Text(
                'Loading parking space...',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: CustomScrollView(
        slivers: [
          // Header with gradient
          SliverAppBar(
            expandedHeight: 200,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Colors.blue.shade900, Colors.purple.shade900],
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    const SizedBox(height: 70),
                    Text(
                      widget.rental.spotName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Spot ${widget.rental.spotId}',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
            backgroundColor: Colors.transparent,
            elevation: 0,
            pinned: true,
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh, color: Colors.white),
                onPressed: _checkOccupancyStatus,
              ),
            ],
          ),

          // Content
          SliverList(
            delegate: SliverChildListDelegate([
              // Status Card
              _buildStatusCard(),
              const SizedBox(height: 20),

              // Timer Card
              _buildTimerCard(),
              const SizedBox(height: 20),

              // Vehicle Info
              _buildVehicleCard(),
              const SizedBox(height: 20),

              // Parking Details
              _buildParkingDetailsCard(),
              const SizedBox(height: 20),

              // Action Buttons
              _buildActionButtons(),
              const SizedBox(height: 40),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors:
              _isOccupied
                  ? [Colors.red.shade900, Colors.orange.shade800]
                  : [Colors.green.shade900, Colors.teal.shade800],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _isOccupied ? Icons.directions_car : Icons.local_parking,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isOccupied ? 'OCCUPIED' : 'VACANT',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _isOccupied
                      ? 'Vehicle detected in parking spot'
                      : 'Parking spot is available',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _isOccupied ? Colors.red : Colors.green,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  _isOccupied ? 'LIVE' : 'READY',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimerCard() {
    final isOvertime = _overtime.inSeconds > 0;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey.shade900,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isOvertime ? 'OVERTIME' : 'TIME REMAINING',
                style: TextStyle(
                  color: isOvertime ? Colors.orange : Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Icon(
                isOvertime ? Icons.warning_amber : Icons.access_time,
                color: isOvertime ? Colors.orange : Colors.blue.shade300,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            isOvertime
                ? _formatDuration(_overtime)
                : _formatDuration(_timeLeft),
            style: TextStyle(
              color: isOvertime ? Colors.orange : Colors.green.shade300,
              fontSize: 42,
              fontWeight: FontWeight.bold,
              fontFamily: 'Monospace',
            ),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value:
                isOvertime
                    ? 1.0
                    : 1.0 -
                        (_timeLeft.inMinutes /
                            widget.rental.endTime
                                .difference(widget.rental.startTime)
                                .inMinutes),
            backgroundColor: Colors.grey.shade800,
            valueColor: AlwaysStoppedAnimation<Color>(
              isOvertime ? Colors.orange : Colors.blue.shade300,
            ),
            minHeight: 6,
            borderRadius: BorderRadius.circular(3),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Start: ${_formatDateTime(widget.rental.startTime)}',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 12,
                ),
              ),
              Text(
                'End: ${_formatDateTime(widget.rental.endTime)}',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 12,
                ),
              ),
            ],
          ),
          if (isOvertime) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.orange.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.attach_money, color: Colors.orange, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    'Penalty: ₹${_penaltyAmount.toStringAsFixed(2)}',
                    style: TextStyle(
                      color: Colors.orange,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildVehicleCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey.shade900,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: Colors.blue.shade800,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.directions_car, color: Colors.white),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.rental.vehicle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Registered Vehicle',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.green.withOpacity(0.5)),
            ),
            child: Text(
              'ACTIVE',
              style: TextStyle(
                color: Colors.green.shade300,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildParkingDetailsCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey.shade900,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Parking Details',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          _buildDetailRow(
            'Total Cost',
            '₹${widget.rental.totalPrice.toStringAsFixed(2)}',
          ),
          _buildDetailRow(
            'Parking Duration',
            '${widget.rental.endTime.difference(widget.rental.startTime).inHours} hours',
          ),
          _buildDetailRow('Spot Number', widget.rental.spotId),
          _buildDetailRow('Location', widget.rental.spotName),
          _buildDetailRow('Status', widget.rental.status),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 14,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    final isOvertime = _overtime.inSeconds > 0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          if (!isOvertime)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _extendParking,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade600,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.access_time, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Extend Parking',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (isOvertime) ...[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _payPenalty,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.warning_amber, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Pay Penalty',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.grey),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Close'),
            ),
          ),
        ],
      ),
    );
  }
}
