import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:new_app/screens/authentication/login_screen.dart';
import 'package:new_app/screens/principal_profile_screen.dart';
import 'package:new_app/screens/notice_post_screen.dart';
import 'package:new_app/screens/fee_reports_screen.dart';
import 'package:new_app/screens/create_admin_screen.dart';

class PrincipalHomeDrawer extends StatelessWidget {
  const PrincipalHomeDrawer({Key? key}) : super(key: key);

  Future<void> _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    if (context.mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Drawer(
      child: Container(
        color: const Color(0xFF1A237E),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 20),
              // Profile section
              StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance.collection('users').doc(user?.uid).snapshots(),
                builder: (context, snapshot) {
                  String name = "Principal";
                  String? photoBase64;

                  if (snapshot.hasData && snapshot.data!.exists) {
                    final data = snapshot.data!.data() as Map<String, dynamic>;
                    name = data['name'] ?? name;
                    photoBase64 = data['photo'];
                  }

                  ImageProvider? imageProvider;
                  if (photoBase64 != null && photoBase64.isNotEmpty) {
                    try {
                      final bytes = base64Decode(photoBase64.contains(',') ? photoBase64.split(',').last : photoBase64);
                      imageProvider = MemoryImage(bytes);
                    } catch (e) {}
                  }

                  return Column(
                    children: [
                      CircleAvatar(
                        radius: 40,
                        backgroundColor: Colors.white.withOpacity(0.2),
                        backgroundImage: imageProvider,
                        child: imageProvider == null
                            ? Text(
                                name.isNotEmpty ? name[0].toUpperCase() : 'P',
                                style: const TextStyle(fontSize: 30, color: Colors.white, fontWeight: FontWeight.bold),
                              )
                            : null,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        name,
                        style: GoogleFonts.outfit(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        "Principal",
                        style: GoogleFonts.outfit(color: Colors.white70, fontSize: 13),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 30),
              _drawerItem(Icons.dashboard_rounded, "Dashboard", () {
                Navigator.pop(context);
                Navigator.pushReplacementNamed(context, '/principalHome');
              }),
              _drawerItem(Icons.person_outline_rounded, "My Profile", () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const PrincipalProfileScreen()));
              }),
              _drawerItem(Icons.people_outline, "Student Directory", () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/viewStudents');
              }),
              _drawerItem(Icons.person_add_alt_1_outlined, "Create HOD", () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateAdminScreen()));
              }),
              _drawerItem(Icons.campaign_outlined, "Post Notice", () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const NoticePostScreen()));
              }),
              _drawerItem(Icons.receipt_long_outlined, "Fee Reports", () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const FeeReportsScreen()));
              }),
              const Spacer(),
              _drawerItem(Icons.logout_rounded, "Logout", () => _logout(context)),
              const SizedBox(height: 25),
            ],
          ),
        ),
      ),
    );
  }

  Widget _drawerItem(IconData icon, String label, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: Colors.white70),
      title: Text(label, style: GoogleFonts.outfit(color: Colors.white, fontSize: 15)),
      onTap: onTap,
    );
  }
}
