import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:new_app/screens/authentication/auth_wrapper.dart';
import 'package:new_app/screens/authentication/login_screen.dart';
import 'package:new_app/screens/faculty_home.dart';
import 'package:new_app/screens/viewstudents_screen.dart';
import 'package:new_app/screens/onboarding/get_started_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  final prefs = await SharedPreferences.getInstance();
  final onboardingDone = prefs.getBool('onboarding_completed') ?? false;

  runApp(MyApp(showOnboarding: !onboardingDone));
}

class MyApp extends StatelessWidget {
  final bool showOnboarding;

  const MyApp({super.key, required this.showOnboarding});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Student Profile Book',
      theme: ThemeData(primarySwatch: Colors.blue),

      // Show onboarding on first launch, otherwise go to AuthWrapper
      home: showOnboarding ? const GetStartedScreen() : const AuthWrapper(),

      // ✅ add routes here
      routes: {
        '/login': (context) => const LoginScreen(),
        '/facultyHome': (context) => const FacultyDashboardScreen(),
        '/viewStudents': (context) => const ViewStudentsScreen(),
      },
    );
  }
}
