import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';
import 'dart:math' as math;

class VehicleDetectionScreen extends StatefulWidget {
  final String parkingId;
  final String spotId;

  const VehicleDetectionScreen({
    Key? key,
    required this.parkingId,
    required this.spotId,
  }) : super(key: key);

  @override
  State<VehicleDetectionScreen> createState() => _VehicleDetectionScreenState();
}

class _VehicleDetectionScreenState extends State<VehicleDetectionScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  StreamSubscription? _spotSubscription;
  bool _isVehicleDetected = false;
  bool _isLoading = true;
  double _distance = 0.0;
  int _batteryLevel = 0;
  String _sensorId = '';
  DateTime? _lastUpdated;

  // Vehicle images based on detection
  final Map<String, String> _vehicleImages = {
    'car': '🚗',
    'bike': '🏍️',
    'suv': '🚙',
    'truck': '🚚',
    'default': '🚗',
  };

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _startRealtimeMonitoring();
  }

  void _initializeAnimations() {
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.elasticOut),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
  }

  void _startRealtimeMonitoring() {
    final spotPath =
        '/parking_spots/mumbai/${widget.parkingId}/spots/${widget.spotId}';

    _spotSubscription = _firestore
        .doc(spotPath)
        .snapshots()
        .listen(
          (snapshot) {
            if (snapshot.exists) {
              final data = snapshot.data() as Map<String, dynamic>;
              final newStatus = data['status'] == 'occupied';
              final newDistance = (data['distance'] ?? 0.0).toDouble();
              final newBattery = (data['battery_level'] ?? 0).toInt();
              final newSensorId = data['sensor_id'] ?? '';

              if (mounted) {
                setState(() {
                  _distance = newDistance;
                  _batteryLevel = newBattery;
                  _sensorId = newSensorId;
                  _lastUpdated = DateTime.now();

                  // Only trigger animation if status changed
                  if (newStatus != _isVehicleDetected) {
                    _isVehicleDetected = newStatus;
                    _triggerAnimation();
                  }
                });
              }
            }

            if (mounted) {
              setState(() {
                _isLoading = false;
              });
            }
          },
          onError: (error) {
            print('Error in spot monitoring: $error');
            if (mounted) {
              setState(() {
                _isLoading = false;
              });
            }
          },
        );
  }

  void _triggerAnimation() {
    if (_isVehicleDetected) {
      _animationController.forward();
    } else {
      _animationController.reverse();
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _spotSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1B3A),
      appBar: AppBar(
        title: const Text('Vehicle Detection'),
        backgroundColor: const Color(0xFF1A4D7A),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _manualRefresh,
          ),
        ],
      ),
      body: _isLoading ? _buildLoadingScreen() : _buildDetectionScreen(),
    );
  }

  Widget _buildLoadingScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Colors.blue.shade300),
          ),
          const SizedBox(height: 20),
          const Text(
            'Connecting to sensor...',
            style: TextStyle(color: Colors.white, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildDetectionScreen() {
    return Stack(
      children: [
        // Background gradient
        Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                _isVehicleDetected
                    ? Colors.orange.shade900
                    : Colors.blue.shade900,
                const Color(0xFF0F1B3A),
              ],
            ),
          ),
        ),

        // Main content
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // Header Card
              _buildHeaderCard(),

              const SizedBox(height: 30),

              // Vehicle Detection Area
              Expanded(child: _buildDetectionArea()),

              // Sensor Info
              _buildSensorInfo(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHeaderCard() {
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _isVehicleDetected ? Colors.orange : Colors.green,
              width: 2,
            ),
          ),
          child: Column(
            children: [
              Text(
                _isVehicleDetected ? '🚗 VEHICLE DETECTED' : '✅ SPOT AVAILABLE',
                style: TextStyle(
                  color: _isVehicleDetected ? Colors.orange : Colors.green,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Spot ${widget.spotId} • ${widget.parkingId}',
                style: const TextStyle(color: Colors.white70, fontSize: 16),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetectionArea() {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Radar-like background
        Container(
          width: 300,
          height: 300,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.blue.withOpacity(0.3), width: 2),
          ),
          child: CustomPaint(
            painter: _RadarPainter(animate: _isVehicleDetected),
          ),
        ),

        // Vehicle Image with Animation
        ScaleTransition(
          scale: _scaleAnimation,
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              width: _isVehicleDetected ? 150 : 0,
              height: _isVehicleDetected ? 150 : 0,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.orange.withOpacity(0.5),
                  width: 3,
                ),
                boxShadow:
                    _isVehicleDetected
                        ? [
                          BoxShadow(
                            color: Colors.orange.withOpacity(0.3),
                            blurRadius: 20,
                            spreadRadius: 5,
                          ),
                        ]
                        : [],
              ),
              child: _isVehicleDetected ? _buildVehicleImage() : null,
            ),
          ),
        ),

        // Distance Indicator
        Positioned(
          bottom: 50,
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.5),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Distance: ${_distance.toStringAsFixed(1)} cm',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVehicleImage() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(_vehicleImages['car']!, style: const TextStyle(fontSize: 60)),
        const SizedBox(height: 10),
        Text(
          'Vehicle Detected',
          style: TextStyle(
            color: Colors.orange.shade300,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildSensorInfo() {
    return SlideTransition(
      position: _slideAnimation,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1A4D7A),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          children: [
            const Text(
              'Sensor Information',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildInfoItem(Icons.power, 'Battery', '$_batteryLevel%'),
                _buildInfoItem(Icons.sensors, 'Sensor', _sensorId),
                _buildInfoItem(
                  Icons.update,
                  'Status',
                  _isVehicleDetected ? 'Active' : 'Idle',
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (_lastUpdated != null)
              Text(
                'Last updated: ${_lastUpdated!.hour}:${_lastUpdated!.minute.toString().padLeft(2, '0')}',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 12,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, color: Colors.blue.shade300, size: 24),
        const SizedBox(height: 5),
        Text(
          label,
          style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  void _manualRefresh() {
    setState(() {
      _isLoading = true;
    });
    // Restart monitoring
    _spotSubscription?.cancel();
    _startRealtimeMonitoring();
  }
}

// Custom painter for radar animation
// Custom painter for radar animation
class _RadarPainter extends CustomPainter {
  final bool animate;
  double _sweepAngle = 0.0;

  _RadarPainter({required this.animate});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint =
        Paint()
          ..color = Colors.blue.withOpacity(0.1)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1;

    // Draw concentric circles
    for (double i = 1; i <= 3; i++) {
      canvas.drawCircle(center, size.width / 2 * i / 3, paint);
    }

    // Animated radar sweep
    if (animate) {
      // Animate the sweep angle
      _sweepAngle = (_sweepAngle + 0.1) % (2 * math.pi);

      final sweepPaint =
          Paint()
            ..color = Colors.orange.withOpacity(0.3)
            ..style = PaintingStyle.fill;

      final sweepPath =
          Path()
            ..moveTo(center.dx, center.dy)
            ..arcTo(
              Rect.fromCircle(center: center, radius: size.width / 2),
              _sweepAngle,
              math.pi / 4, // 45 degrees
              false,
            )
            ..close();

      canvas.drawPath(sweepPath, sweepPaint);
    }

    // Draw cross lines
    canvas.drawLine(
      Offset(center.dx - size.width / 2, center.dy),
      Offset(center.dx + size.width / 2, center.dy),
      paint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - size.height / 2),
      Offset(center.dx, center.dy + size.height / 2),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
