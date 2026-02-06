import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:new_app/screens/authentication/login_screen.dart';
import 'package:new_app/screens/admin_profile_screen.dart';
import 'package:new_app/screens/create_faculty_screen.dart';
import 'package:new_app/screens/notice_post_screen.dart';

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
      child: Column(
        children: [
          // Header with Admin Info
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

              return Container(
                width: double.infinity,
                padding: const EdgeInsets.only(top: 60, bottom: 30, left: 20, right: 20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.indigo.shade800, Colors.indigo.shade600],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 35,
                      backgroundColor: Colors.white.withOpacity(0.2),
                      backgroundImage: imageProvider,
                      child: imageProvider == null
                        ? Text(
                            name.isNotEmpty ? name[0].toUpperCase() : 'A',
                            style: const TextStyle(fontSize: 30, color: Colors.white, fontWeight: FontWeight.bold),
                          )
                        : null,
                    ),
                    const SizedBox(height: 15),
                    Text(
                      name,
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      dept,
                      style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 13),
                    ),
                  ],
                ),
              );
            },
          ),
          
          const SizedBox(height: 10),
          
          _drawerItem(
            icon: Icons.dashboard_outlined,
            title: "Dashboard",
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacementNamed(context, '/adminHome');
            },
          ),
          _drawerItem(
            icon: Icons.person_outline,
            title: "My Profile",
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => AdminProfileScreen()));
            },
          ),
          _drawerItem(
            icon: Icons.people_outline,
            title: "View Students",
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/viewStudents');
            },
          ),
          _drawerItem(
            icon: Icons.person_add_alt_1_outlined,
            title: "Create Faculty",
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateFacultyScreen()));
            },
          ),
          _drawerItem(
            icon: Icons.campaign_outlined,
            title: "Post Notice",
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const NoticePostScreen()));
            },
          ),
          
          const Spacer(),
          const Divider(),
          _drawerItem(
            icon: Icons.logout_rounded,
            title: "Logout",
            color: Colors.red.shade700,
            onTap: () => _logout(context),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _drawerItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? color,
  }) {
    return ListTile(
      leading: Icon(icon, color: color ?? Colors.blueGrey.shade700),
      title: Text(
        title,
        style: TextStyle(
          color: color ?? Colors.blueGrey.shade900,
          fontWeight: FontWeight.w500,
          fontSize: 15,
        ),
      ),
      onTap: onTap,
      dense: true,
      visualDensity: VisualDensity.compact,
    );
  }
}
