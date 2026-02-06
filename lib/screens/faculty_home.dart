import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:new_app/screens/faculty_home_drawer.dart';
import 'package:new_app/screens/faculty_leaveapproval_screen.dart';
import 'package:new_app/screens/faculty_profile_screen.dart';
import 'package:new_app/screens/viewstudents_screen.dart';
import 'package:new_app/screens/notice_post_screen.dart';
import 'package:new_app/widgets/notice_board_widget.dart';
import 'package:new_app/widgets/skeleton_loader.dart';
import 'common/assign_task_screen.dart';
import 'common/task_management_screen.dart';

class FacultyDashboardScreen extends StatelessWidget {
  const FacultyDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text("Faculty Dashboard", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.blueGrey.shade900,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.notifications_none_rounded),
          ),
        ],
      ),
      drawer: const FacultyHomeDrawer(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Welcome Header
            StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection('faculty').doc(user?.uid).snapshots(),
              builder: (context, snapshot) {
                String name = "Faculty";
                if (snapshot.hasData && snapshot.data!.exists) {
                  name = (snapshot.data!.data() as Map<String, dynamic>)['name'] ?? "Faculty";
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Welcome back,", style: TextStyle(color: Colors.grey.shade600, fontSize: 16)),
                    Text(name, style: TextStyle(color: Colors.blueGrey.shade900, fontSize: 28, fontWeight: FontWeight.bold)),
                  ],
                );
              },
            ),

            const SizedBox(height: 30),

            // Stats Section
            Row(
              children: [
                Expanded(
                  child: _statCard(
                    context,
                    "Total Students",
                    StreamBuilder<DocumentSnapshot>(
                      stream: FirebaseFirestore.instance.collection('faculty').doc(user?.uid).snapshots(),
                      builder: (context, facultySnap) {
                        if (!facultySnap.hasData) return const Text("...", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold));
                        
                        final facultyData = facultySnap.data?.data() as Map<String, dynamic>?;
                        final dept = facultyData?['department'] as String?;
                        
                        if (dept == null) return const Text("...", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold));
                        
                        return StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('students')
                              .where('department', isEqualTo: dept)
                              .snapshots(),
                          builder: (context, snap) => Text(
                            snap.hasData ? snap.data!.docs.length.toString() : "...",
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                          ),
                        );
                      },
                    ),
                    Icons.people_rounded,
                    Colors.blue,
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: _statCard(
                    context,
                    "Pending Leaves",
                    StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('faculty')
                          .doc(user?.uid)
                          .collection('leave_requests')
                          .where('status', isEqualTo: 'pending')
                          .snapshots(),
                      builder: (context, snap) => Text(
                        snap.hasData ? snap.data!.docs.length.toString() : "...",
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                    ),
                    Icons.mail_outline_rounded,
                    Colors.orange,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 30),

            // 3. Noteboard (Audit Logs)
            Text("Department Noteboard",
                style: TextStyle(color: Colors.blueGrey.shade900, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.blue.shade50),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4)),
                ],
              ),
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('audit_logs')
                    .orderBy('timestamp', descending: true)
                    .limit(5)
                    .snapshots(),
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
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _getLogIcon(action),
                            size: 14,
                            color: Colors.blue.shade700,
                          ),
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
            Text("Quick Actions",
                style: TextStyle(color: Colors.blueGrey.shade900, fontSize: 18, fontWeight: FontWeight.bold)),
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
                  "View Students",
                  Icons.folder_shared_outlined,
                  Colors.indigo,
                  () => Navigator.pushNamed(context, '/viewStudents'),
                ),
                _actionCard(
                  context,
                  "Approvals",
                  Icons.verified_user_outlined,
                  Colors.teal,
                  () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FacultyLeaveApprovalScreen())),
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
                  "Update Profile",
                  Icons.manage_accounts_outlined,
                  Colors.purple,
                  () => Navigator.push(context, MaterialPageRoute(builder: (_) => FacultyProfileScreen())),
                ),
                _actionCard(
                  context,
                  "Messages",
                  Icons.chat_bubble_outline_rounded,
                  Colors.pink,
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
                  "Manage Tasks",
                  Icons.task_alt_rounded,
                  Colors.green,
                  () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TaskManagementScreen())),
                ),
              ],
            ),

            const SizedBox(height: 30),

            // 4. Recent Activities (Placeholder for now)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("Recent Leave Requests",
                    style: TextStyle(color: Colors.blueGrey.shade900, fontSize: 18, fontWeight: FontWeight.bold)),
                TextButton(
                  onPressed: () =>
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const FacultyLeaveApprovalScreen())),
                  child: const Text("View All"),
                ),
              ],
            ),
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('faculty')
                  .doc(user?.uid)
                  .collection('leave_requests')
                  .orderBy('requestedAt', descending: true)
                  .limit(3)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const SizedBox();
                final docs = snapshot.data!.docs;
                if (docs.isEmpty) return const Center(child: Text("No recent requests"));

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    return Card(
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: Colors.grey.shade200),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: data['status'] == 'pending' ? Colors.orange.shade50 : Colors.green.shade50,
                          child: Icon(
                            data['status'] == 'pending' ? Icons.hourglass_empty : Icons.check_circle_outline,
                            color: data['status'] == 'pending' ? Colors.orange : Colors.green,
                            size: 20,
                          ),
                        ),
                        title: Text("Request #${docs[index].id.substring(0, 5)}",
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(data['reason'] ?? "No reason provided", maxLines: 1, overflow: TextOverflow.ellipsis),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => Navigator.push(
                            context, MaterialPageRoute(builder: (_) => const FacultyLeaveApprovalScreen())),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _statCard(BuildContext context, String label, Widget value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.grey.shade100, blurRadius: 10, offset: const Offset(0, 5)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 15),
          value,
          Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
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
                  style:
                      TextStyle(color: Colors.blueGrey.shade800, fontWeight: FontWeight.w600, fontSize: 13)),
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
