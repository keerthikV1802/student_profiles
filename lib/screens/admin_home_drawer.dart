import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:new_app/screens/authentication/login_screen.dart';
import 'package:new_app/screens/admin_profile_screen.dart';
import 'package:new_app/screens/create_faculty_screen.dart';
import 'package:new_app/screens/notice_post_screen.dart';
import 'package:new_app/screens/fee_reports_screen.dart';

class AdminHomeDrawer extends StatelessWidget {
  const AdminHomeDrawer({Key? key}) : super(key: key);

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
        color: const Color(0xFF4527A0),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 20),
              // Profile section
              StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance.collection('hod').doc(user?.uid).snapshots(),
                builder: (context, snapshot) {
                  String name = "Admin User";
                  String dept = "Department HOD";
                  String? photoBase64;

                  if (snapshot.hasData && snapshot.data!.exists) {
                    final data = snapshot.data!.data() as Map<String, dynamic>;
                    name = data['name'] ?? name;
                    dept = data['department'] ?? dept;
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
                                name.isNotEmpty ? name[0].toUpperCase() : 'A',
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
                        dept,
                        style: GoogleFonts.outfit(color: Colors.white70, fontSize: 13),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 30),
              _drawerItem(Icons.dashboard_rounded, "Dashboard", () {
                Navigator.pop(context);
                Navigator.pushReplacementNamed(context, '/adminHome');
              }),
              _drawerItem(Icons.person_outline_rounded, "My Profile", () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => AdminProfileScreen()));
              }),
              _drawerItem(Icons.people_outline, "View Students", () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/viewStudents');
              }),
              _drawerItem(Icons.person_add_alt_1_outlined, "Create Faculty", () async {
                Navigator.pop(context);
                // Fetch HOD's department to restrict faculty creation
                final uid = FirebaseAuth.instance.currentUser?.uid;
                String? dept;
                if (uid != null) {
                  final doc = await FirebaseFirestore.instance.collection('hod').doc(uid).get();
                  dept = doc.data()?['department'];
                }
                if (context.mounted) {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => CreateFacultyScreen(restrictedDepartment: dept)));
                }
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
              const SizedBox(height: 20),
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
