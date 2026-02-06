import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:new_app/screens/authentication/login_screen.dart';
import 'package:new_app/screens/faculty_profile_screen.dart';
import 'package:new_app/screens/faculty_leaveapproval_screen.dart';
import 'package:new_app/screens/viewstudents_screen.dart';
import 'package:new_app/screens/notice_post_screen.dart';

class FacultyHomeDrawer extends StatelessWidget {
  const FacultyHomeDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    
    return Drawer(
      child: Column(
        children: [
          // Professional Header
          StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance.collection('faculty').doc(user?.uid).snapshots(),
            builder: (context, snapshot) {
              String name = "Faculty";
              String dept = "Department";
              String? photoBase64;

              if (snapshot.hasData && snapshot.data!.exists) {
                final data = snapshot.data!.data() as Map<String, dynamic>;
                name = data['name'] ?? "Faculty";
                dept = data['department'] ?? "Department";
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
                padding: const EdgeInsets.fromLTRB(20, 50, 20, 20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.blueGrey.shade900, Colors.blueGrey.shade800],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 35,
                      backgroundColor: Colors.white,
                      backgroundImage: imageProvider,
                      child: imageProvider == null
                        ? Text(
                            name.isNotEmpty ? name[0].toUpperCase() : 'F',
                            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.blueGrey.shade900),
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
                      style: TextStyle(color: Colors.blueGrey.shade200, fontSize: 14),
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
              Navigator.pushReplacementNamed(context, '/facultyHome');
            },
          ),
          _drawerItem(
            icon: Icons.person_outline,
            title: "My Profile",
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => FacultyProfileScreen()));
            },
          ),
          _drawerItem(
            icon: Icons.people_outline,
            title: "Student Directory",
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/viewStudents');
            },
          ),
          _drawerItem(
            icon: Icons.assignment_turned_in_outlined,
            title: "Leave Approvals",
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const FacultyLeaveApprovalScreen()));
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
            color: Colors.redAccent,
            onTap: () async {
              await FirebaseAuth.instance.signOut();
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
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
        ),
      ),
      onTap: onTap,
      dense: true,
      visualDensity: VisualDensity.compact,
    );
  }
}
