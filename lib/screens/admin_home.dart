import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'admin_home_drawer.dart';
import 'admin_profile_screen.dart';
import 'create_faculty_screen.dart';
import 'notice_post_screen.dart';
import '../widgets/notice_board_widget.dart';
import '../widgets/skeleton_loader.dart';
import 'common/assign_task_screen.dart';
import 'common/task_management_screen.dart';
import 'administrative_leaves_screen.dart';

class AdminHome extends StatefulWidget {
  const AdminHome({super.key});

  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return StreamBuilder<DocumentSnapshot>(
      stream: _db.collection('hod').doc(user?.uid).snapshots(),
      builder: (context, hodSnap) {
        String name = "HOD";
        String? dept;
        if (hodSnap.hasData && hodSnap.data!.exists) {
          final data = hodSnap.data!.data() as Map<String, dynamic>;
          name = data['name'] ?? "HOD";
          dept = data['department'];
        }

        return Scaffold(
          backgroundColor: Colors.grey.shade50,
          appBar: AppBar(
            title: const Text("HOD Dashboard", style: TextStyle(fontWeight: FontWeight.bold)),
            backgroundColor: Colors.white,
            foregroundColor: Colors.indigo.shade900,
            elevation: 0,
            actions: [
              IconButton(
                onPressed: () async {
                  await FirebaseAuth.instance.signOut();
                  Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
                },
                icon: const Icon(Icons.logout_rounded),
              )
            ],
          ),
          drawer: const AdminHomeDrawer(),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Welcome Header
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Welcome back,", style: TextStyle(color: Colors.grey.shade600, fontSize: 16)),
                    Text(name,
                        style: TextStyle(
                            color: Colors.indigo.shade900, fontSize: 28, fontWeight: FontWeight.bold)),
                  ],
                ),

                const SizedBox(height: 25),

                // 2. Stats Section
                Row(
                  children: [
                    Expanded(
                      child: (dept == null) 
                        ? _statCard("Faculty", "...", Icons.people_alt_rounded, Colors.blue)
                        : StreamBuilder<QuerySnapshot>(
                            stream: _db.collection('faculty').where('department', isEqualTo: dept).snapshots(),
                            builder: (context, snap) {
                              final count = snap.hasData ? snap.data!.docs.length : 0;
                              return _statCard("Faculty", "$count Active", Icons.people_alt_rounded, Colors.blue);
                            },
                          ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: (dept == null)
                        ? _statCard("Students", "...", Icons.school_rounded, Colors.indigo)
                        : StreamBuilder<QuerySnapshot>(
                            stream: _db.collection('students').where('department', isEqualTo: dept).snapshots(),
                            builder: (context, snap) {
                              final count = snap.hasData ? snap.data!.docs.length : 0;
                              return _statCard("Students", "$count Total", Icons.school_rounded, Colors.indigo);
                            },
                          ),
                    ),
                  ],
                ),

                const SizedBox(height: 30),

                // 3. Department Noteboard
                Text("Department Noteboard",
                    style: TextStyle(color: Colors.indigo.shade900, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.indigo.shade50),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4)),
                    ],
                  ),
                  child: StreamBuilder<QuerySnapshot>(
                    stream: _db.collection('audit_logs').orderBy('timestamp', descending: true).limit(5).snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Column(
                          children: List.generate(5, (index) => const SkeletonListTile()),
                        );
                      }
                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.all(20),
                          child: Center(
                              child: Text("No recent activities", style: TextStyle(color: Colors.grey.shade400))),
                        );
                      }

                      final logs = snapshot.data!.docs;
                      return ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: logs.length,
                        separatorBuilder: (context, index) => Divider(height: 1, color: Colors.grey.shade100),
                        itemBuilder: (context, index) {
                          final log = logs[index].data() as Map<String, dynamic>;
                          final timestamp = (log['timestamp'] as Timestamp?)?.toDate();
                          final action = (log['action'] ?? "Activity").toString();
                          final actor = (log['actorName'] ?? "Unknown").toString();

                          return ListTile(
                            dense: true,
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(color: Colors.indigo.shade50, shape: BoxShape.circle),
                              child: Icon(_getLogIcon(action), size: 14, color: Colors.indigo.shade700),
                            ),
                            title: RichText(
                              text: TextSpan(
                                style: TextStyle(color: Colors.blueGrey.shade800, fontSize: 13),
                                children: [
                                  TextSpan(text: actor, style: const TextStyle(fontWeight: FontWeight.bold)),
                                  TextSpan(text: " $action"),
                                ],
                              ),
                            ),
                            subtitle: Text(
                              timestamp != null ? DateFormat('hh:mm a, MMM d').format(timestamp) : "Recently",
                              style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),

                const SizedBox(height: 25),
                const NoticeBoardWidget(),

                const SizedBox(height: 30),

                // 4. Quick Actions
                Text("Admin Actions",
                    style: TextStyle(color: Colors.indigo.shade900, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 15),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  mainAxisSpacing: 15,
                  crossAxisSpacing: 15,
                  childAspectRatio: 1.5,
                  children: [
                    _actionCard(
                      context,
                      "Create Faculty",
                      Icons.person_add_alt_1_rounded,
                      Colors.blue,
                      () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateFacultyScreen())),
                    ),
                    _actionCard(
                      context,
                      "My Profile",
                      Icons.account_circle_outlined,
                      Colors.indigo,
                      () => Navigator.push(context, MaterialPageRoute(builder: (_) => AdminProfileScreen())),
                    ),
                    _actionCard(
                      context,
                      "View Students",
                      Icons.folder_shared_outlined,
                      Colors.teal,
                      () => Navigator.pushNamed(context, '/viewStudents'),
                    ),
                    _actionCard(
                      context,
                      "Post Notice",
                      Icons.campaign_outlined,
                      Colors.orange,
                      () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NoticePostScreen())),
                    ),
                    _actionCard(
                      context,
                      "Reports",
                      Icons.analytics_outlined,
                      Colors.purple,
                      () {},
                    ),
                    _actionCard(
                      context,
                      "Assign Task",
                      Icons.assignment_add,
                      Colors.blueAccent,
                      () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AssignTaskScreen())),
                    ),
                    _actionCard(
                      context,
                      "Leave Records",
                      Icons.history_edu_rounded,
                      Colors.teal.shade700,
                      () => Navigator.push(
                        context, 
                        MaterialPageRoute(
                          builder: (_) => AdministrativeLeavesScreen(restrictedDepartment: dept)
                        )
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _statCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 12),
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          Text(title, style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _actionCard(BuildContext context, String title, IconData icon, Color color, VoidCallback onTap) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.shade100),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 30),
              const SizedBox(height: 10),
              Text(title,
                  style: TextStyle(color: Colors.blueGrey.shade800, fontWeight: FontWeight.w600, fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getLogIcon(String action) {
    final act = action.toLowerCase();
    if (act.contains('added') || act.contains('create')) return Icons.add_circle_outline;
    if (act.contains('updated') || act.contains('edit')) return Icons.edit_outlined;
    if (act.contains('student')) return Icons.person_outline;
    if (act.contains('leave')) return Icons.mail_outline;
    return Icons.info_outline;
  }
}
