import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../student_home.dart';
import '../faculty_home.dart';
import '../admin_home.dart';
import '../principal_home.dart';
import '../payment_editor_home.dart';
import 'login_screen.dart';
import '../../widgets/skeleton_loader.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // 1. If connection is active but still waiting
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Skeleton(height: 100, width: 100, borderRadius: 50),
                    SizedBox(height: 30),
                    Skeleton(height: 20, width: 200),
                    SizedBox(height: 10),
                    Skeleton(height: 20, width: 150),
                  ],
                ),
              ),
            ),
          );
        }

        // 2. If user is logged in
        if (snapshot.hasData && snapshot.data != null) {
          return FutureBuilder<DocumentSnapshot>(
            future: FirebaseFirestore.instance
                .collection('users')
                .doc(snapshot.data!.uid)
                .get(),
            builder: (context, roleSnap) {
              if (roleSnap.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Skeleton(height: 100, width: 100, borderRadius: 50),
                          SizedBox(height: 30),
                          Skeleton(height: 20, width: 200),
                        ],
                      ),
                    ),
                  ),
                );
              }

              if (roleSnap.hasData && roleSnap.data!.exists) {
                final data = roleSnap.data!.data() as Map<String, dynamic>;
                final role = data['role'];

                switch (role) {
                  case 'student':
                    return const StudentHomeScreen();
                  case 'faculty':
                    return const FacultyDashboardScreen();
                  case 'admin':
                    return const AdminHome();
                  case 'principal':
                    return const PrincipalHome();
                  case 'paymenteditor':
                    return const PaymentEditorHome();
                  default:
                    return const LoginScreen();
                }
              }

              // If data doesn't exist in Firestore, sign out and go to login
              FirebaseAuth.instance.signOut();
              return const LoginScreen();
            },
          );
        }

        // 3. User not logged in
        return const LoginScreen();
      },
    );
  }
}
