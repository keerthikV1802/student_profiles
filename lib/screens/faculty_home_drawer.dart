import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:new_app/screens/authentication/login_screen.dart';
import 'package:new_app/screens/faculty_profile_screen.dart';
import 'package:new_app/screens/faculty_leaveapproval_screen.dart';
import 'package:new_app/screens/viewstudents_screen.dart';
import 'package:new_app/screens/notice_post_screen.dart';
import 'package:new_app/screens/fee_reports_screen.dart';
import 'package:new_app/screens/common/assign_task_screen.dart';

class FacultyHomeDrawer extends StatelessWidget {
  const FacultyHomeDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    
    return Drawer(
      backgroundColor: Colors.white,
      child: Column(
        children: [
          // Premium Gradient Header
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
                padding: const EdgeInsets.fromLTRB(24, 60, 24, 24),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF00695C), Color(0xFF00897B), Color(0xFF26A69A)],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white.withOpacity(0.3), width: 2),
                      ),
                      child: CircleAvatar(
                        radius: 38,
                        backgroundColor: Colors.white.withOpacity(0.2),
                        backgroundImage: imageProvider,
                        child: imageProvider == null
                          ? Text(
                              name.isNotEmpty ? name[0].toUpperCase() : 'F',
                              style: GoogleFonts.outfit(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white),
                            )
                          : null,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      name,
                      style: GoogleFonts.outfit(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        dept,
                        style: GoogleFonts.outfit(color: Colors.white.withOpacity(0.9), fontSize: 12),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          
          const SizedBox(height: 8),
          
          // Menu Items
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                _drawerItem(
                  icon: Icons.dashboard_rounded,
                  title: "Dashboard",
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.pushReplacementNamed(context, '/facultyHome');
                  },
                ),
                _drawerItem(
                  icon: Icons.person_rounded,
                  title: "My Profile",
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const FacultyProfileScreen()));
                  },
                ),
                _drawerItem(
                  icon: Icons.people_rounded,
                  title: "Student Directory",
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const ViewStudentsScreen()));
                  },
                ),
                _drawerItem(
                  icon: Icons.event_available_rounded,
                  title: "Leave Approvals",
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const FacultyLeaveApprovalScreen()));
                  },
                ),
                _drawerItem(
                  icon: Icons.campaign_rounded,
                  title: "Post Notice",
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const NoticePostScreen()));
                  },
                ),
                _drawerItem(
                  icon: Icons.receipt_long_rounded,
                  title: "Fee Reports",
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const FeeReportsScreen()));
                  },
                ),
                _drawerItem(
                  icon: Icons.checklist_rounded,
                  title: "Task Management",
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const AssignTaskScreen(initialIndex: 1)));
                  },
                ),
              ],
            ),
          ),
          
          // Logout Section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: Colors.grey.shade200)),
            ),
            child: _drawerItem(
              icon: Icons.logout_rounded,
              title: "Logout",
              color: Colors.red.shade400,
              onTap: () async {
                await FirebaseAuth.instance.signOut();
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              },
            ),
          ),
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
    final itemColor = color ?? const Color(0xFF00695C);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: itemColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: itemColor, size: 20),
                ),
                const SizedBox(width: 14),
                Text(
                  title,
                  style: GoogleFonts.outfit(
                    color: color ?? Colors.grey.shade800,
                    fontWeight: FontWeight.w500,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
