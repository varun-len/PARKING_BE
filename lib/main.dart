import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:parking_user/Splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "AIzaSyC9DvYFM4o1NT2vJ08D-YZj1mHrWT_ExdQ",
      projectId: "parking-a7742",
      messagingSenderId: "1007893479099",
      appId: "1:1007893479099:android:77836b36e63eb44099339e",
    ),
  );
  runApp(StableParkingSplashScreen(onAnimationComplete: () {}));
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(body: Center(child: Text('Hello World!'))),
    );
  }
}
