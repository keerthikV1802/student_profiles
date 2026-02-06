import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'principal_home_drawer.dart';
import 'notice_post_screen.dart';
import '../widgets/notice_board_widget.dart';
import '../widgets/skeleton_loader.dart';
import 'administrative_leaves_screen.dart';

class PrincipalHome extends StatefulWidget {
  const PrincipalHome({super.key});

  @override
  State<PrincipalHome> createState() => _PrincipalHomeState();
}

class _PrincipalHomeState extends State<PrincipalHome> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text("Admin Dashboard", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.blueGrey.shade900,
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
      drawer: const PrincipalHomeDrawer(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Leadership Header
            StreamBuilder<DocumentSnapshot>(
              stream: _db.collection('users').doc(user?.uid).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Skeleton(height: 26, width: 150);
                }
                String name = "Principal";
                if (snapshot.hasData && snapshot.data!.exists) {
                  name = (snapshot.data!.data() as Map<String, dynamic>)['name'] ?? "Principal";
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("College Administration", style: TextStyle(color: Colors.grey.shade600, fontSize: 14, letterSpacing: 1.2)),
                    Text(name,
                        style: TextStyle(
                            color: Colors.blueGrey.shade900, fontSize: 26, fontWeight: FontWeight.bold)),
                  ],
                );
              },
            ),

            const SizedBox(height: 25),

            // 2. High-Level Stats
            Row(
              children: [
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: _db.collection('students').snapshots(),
                    builder: (context, snap) {
                      if (!snap.hasData) return const Skeleton(height: 80, width: double.infinity, borderRadius: 20);
                      final departments = <String>{};
                      for (var doc in snap.data!.docs) {
                        final data = doc.data() as Map<String, dynamic>;
                        final dept = data['department'] as String?;
                        if (dept != null && dept.isNotEmpty) departments.add(dept);
                      }
                      return _statCard("Total Departments", departments.length.toString(), Icons.business_rounded, Colors.teal);
                    },
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: _db.collection('faculty').snapshots(),
                    builder: (context, snap) {
                      if (!snap.hasData) return const Skeleton(height: 80, width: double.infinity, borderRadius: 20);
                      final count = snap.data!.docs.length;
                      return _statCard("Total Faculty", count.toString(), Icons.people_outline, Colors.blueGrey);
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 30),

            // 3. College Activity Board
            Text("College Activity Noteboard",
                style: TextStyle(color: Colors.blueGrey.shade900, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.blueGrey.shade50),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.01), blurRadius: 10, offset: const Offset(0, 4)),
                ],
              ),
              child: StreamBuilder<QuerySnapshot>(
                stream: _db.collection('audit_logs').orderBy('timestamp', descending: true).limit(10).snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Column(
                      children: List.generate(5, (index) => const SkeletonListTile()),
                    );
                  }
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(30),
                      child: Center(
                          child: Text("No systematic activities logged", style: TextStyle(color: Colors.grey.shade400))),
                    );
                  }

                  final logs = snapshot.data!.docs;
                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: logs.length,
                    separatorBuilder: (context, index) => Divider(height: 1, color: Colors.grey.shade50),
                    itemBuilder: (context, index) {
                      final log = logs[index].data() as Map<String, dynamic>;
                      final timestamp = (log['timestamp'] as Timestamp?)?.toDate();
                      final action = (log['action'] ?? "Activity").toString();
                      final actor = (log['actorName'] ?? "Unknown").toString();
                      final dept = (log['dept'] ?? "General").toString();

                      return ListTile(
                        dense: true,
                        leading: CircleAvatar(
                          radius: 12,
                          backgroundColor: Colors.blueGrey.shade50,
                          child: Icon(_getLogIcon(action), size: 12, color: Colors.blueGrey),
                        ),
                        title: Text("$actor ($dept)", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                        subtitle: Text(action, style: TextStyle(color: Colors.grey.shade600, fontSize: 11)),
                        trailing: Text(
                          timestamp != null ? DateFormat('hh:mm a').format(timestamp) : "",
                          style: TextStyle(color: Colors.grey.shade400, fontSize: 10),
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

            // 4. Leadership Actions
            Text("Admin Tools",
                style: TextStyle(color: Colors.blueGrey.shade900, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(
                  child: _actionCard(
                    context,
                    "Student Directory",
                    Icons.folder_shared_outlined,
                    Colors.blueGrey,
                    () => Navigator.pushNamed(context, '/viewStudents'),
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: _actionCard(
                    context,
                    "Institutional Reports",
                    Icons.assessment_outlined,
                    Colors.blueGrey,
                    () {},
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(
                  child: _actionCard(
                    context,
                    "Post Notice",
                    Icons.campaign_outlined,
                    Colors.orange,
                    () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NoticePostScreen())),
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: _actionCard(
                    context,
                    "Institutional Leaves",
                    Icons.history_edu_rounded,
                    Colors.teal.shade700,
                    () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdministrativeLeavesScreen())),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.01), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 12),
          Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          Text(title, style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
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
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.shade100),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 32),
              const SizedBox(height: 12),
              Text(title,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.blueGrey.shade800, fontWeight: FontWeight.w600, fontSize: 12)),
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
