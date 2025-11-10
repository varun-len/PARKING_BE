import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math';
import 'package:firebase_core/firebase_core.dart';
import 'package:parking_user/Home_screen.dart';
import 'package:parking_user/auth/login_screen.dart';
import 'package:parking_user/dashboard_screen.dart';
import 'package:parking_user/signup_screen.dart';

class StableParkingSplashScreen extends StatefulWidget {
  final VoidCallback onAnimationComplete;

  const StableParkingSplashScreen({
    super.key,
    required this.onAnimationComplete,
  });

  @override
  State<StableParkingSplashScreen> createState() =>
      _StableParkingSplashScreenState();
}

class _StableParkingSplashScreenState extends State<StableParkingSplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _rotationAnimation;

  final List<String> _loadingTexts = [
    "🚗 Scanning for available parking...",
    "📡 Connecting to smart sensors...",
    "🗺️ Calculating optimal routes...",
    "💳 Preparing payment systems...",
    "✅ Ready to park!",
  ];

  int _currentTextIndex = 0;
  Timer? _textTimer;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
  }

  void _initializeAnimations() {
    _controller = AnimationController(
      duration: const Duration(milliseconds: 3000),
      vsync: this,
    );

    // Simple scale animation
    _scaleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticOut));

    // Simple fade animation
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));

    // Rotation animation
    _rotationAnimation = Tween<double>(
      begin: 0.0,
      end: 2 * pi,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    _controller.forward().then((_) {
      _cleanupTimers();
      widget.onAnimationComplete();
    });

    _startTextAnimation();
  }

  void _startTextAnimation() {
    _textTimer = Timer.periodic(const Duration(milliseconds: 800), (timer) {
      if (mounted && _controller.value < 0.9) {
        setState(() {
          _currentTextIndex = (_currentTextIndex + 1) % _loadingTexts.length;
        });
      } else {
        timer.cancel();
      }
    });
  }

  void _cleanupTimers() {
    _textTimer?.cancel();
  }

  @override
  void dispose() {
    _cleanupTimers();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A4D7A),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Main Logo with Simple Animations
            _buildStableLogo(),

            const SizedBox(height: 40),

            // App Title
            _buildAppTitle(),

            const SizedBox(height: 20),

            // Loading Text
            _buildLoadingText(),

            const SizedBox(height: 40),

            // Simple Progress Indicator
            _buildProgressIndicator(),

            const SizedBox(height: 20),

            // Percentage
            _buildPercentage(),
          ],
        ),
      ),
    );
  }

  Widget _buildStableLogo() {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Background circle
        Container(
          width: 150,
          height: 150,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
        ),

        // Rotating container
        RotationTransition(
          turns: _rotationAnimation,
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: const Icon(
              Icons.local_parking,
              size: 60,
              color: Color(0xFF1A4D7A),
            ),
          ),
        ),

        // Scale effect
        ScaleTransition(
          scale: _scaleAnimation,
          child: Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withOpacity(0.3),
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAppTitle() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Column(
        children: [
          const Text(
            'PARK SMART',
            style: TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: 2.0,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Intelligent Parking Solutions',
            style: TextStyle(
              fontSize: 16,
              color: Colors.white.withOpacity(0.8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingText() {
    return SizedBox(
      height: 40,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 500),
        child: Text(
          _loadingTexts[_currentTextIndex],
          key: ValueKey(_currentTextIndex),
          style: const TextStyle(fontSize: 16, color: Colors.white),
          textAlign: TextAlign.center,
        ),
        transitionBuilder: (Widget child, Animation<double> animation) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  Widget _buildProgressIndicator() {
    return Container(
      width: 200,
      height: 4,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.3),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Stack(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 100),
            width: 200 * _controller.value,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPercentage() {
    return Text(
      '${(_controller.value * 100).toInt()}%',
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
    );
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: FirebaseOptions(
      apiKey: "AIzaSyC9DvYFM4o1NT2vJ08D-YZj1mHrWT_ExdQ",
      appId: "1:1007893479099:android:77836b36e63eb44099339e",
      messagingSenderId: "1007893479099",
      projectId: "parking-a7742",
    ),
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Park Smart',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
      home: const SplashWrapper(),
      routes: {
        '/home': (context) => DashboardScreen(),
        '/register': (context) => ParkingOwnerRegisterScreen(),
        '/login': (context) => LoginScreen(),
        // Replace HomeScreen with your actual homepage widget
      },
    );
  }
}

class SplashWrapper extends StatefulWidget {
  const SplashWrapper({super.key});

  @override
  State<SplashWrapper> createState() => _SplashWrapperState();
}

class _SplashWrapperState extends State<SplashWrapper> {
  bool _showSplash = true;

  @override
  Widget build(BuildContext context) {
    return _showSplash
        ? StableParkingSplashScreen(
          onAnimationComplete: () {
            // Add a small delay for smooth transition
            Future.delayed(const Duration(milliseconds: 300), () {
              if (mounted) {
                setState(() {
                  _showSplash = false;
                });
              }
            });
          },
        )
        : const LoginScreen();
  }
}

class MainParkingScreen extends StatelessWidget {
  const MainParkingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Park Smart'),
        backgroundColor: const Color(0xFF1A4D7A),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A4D7A), Color(0xFF0F1B3A)],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.directions_car, size: 80, color: Colors.white),
              const SizedBox(height: 20),
              const Text(
                'Welcome to Park Smart!',
                style: TextStyle(
                  fontSize: 24,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Find the perfect parking spot',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.white.withOpacity(0.8),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
