import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:new_app/screens/faculty_home_drawer.dart';
import 'package:new_app/screens/faculty_leaveapproval_screen.dart';
import 'package:new_app/screens/faculty_profile_screen.dart';
import 'package:new_app/screens/viewstudents_screen.dart';
import 'package:new_app/screens/notice_post_screen.dart';
import 'package:new_app/screens/fee_reports_screen.dart';
import 'package:new_app/widgets/animated_counter.dart';
import 'package:new_app/widgets/notice_board_widget.dart';
import 'package:new_app/widgets/skeleton_loader.dart';
import 'package:new_app/widgets/premium_bottom_nav.dart';
import 'package:new_app/widgets/animated_pagination.dart';
import 'package:new_app/widgets/recent_activity_widget.dart';
import 'common/assign_task_screen.dart';

class FacultyDashboardScreen extends StatefulWidget {
  const FacultyDashboardScreen({super.key});

  @override
  State<FacultyDashboardScreen> createState() => _FacultyDashboardScreenState();
}

class _FacultyDashboardScreenState extends State<FacultyDashboardScreen> {
  int _currentIndex = 0;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      drawer: const FacultyHomeDrawer(),
      body: Stack(
        children: [
          // Gradient Background
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.15,1.0], 
                colors: [
                  Color(0xFF00695C),
                  Color(0xFF26A69A),
                  Color(0xFFF8FAFC),
                ],
              ),
            ),
          ),
          // Page Content
          IndexedStack(
            index: _currentIndex,
            children: [
              _FacultyHomeTab(scaffoldKey: _scaffoldKey),
              const ViewStudentsScreen(),
              const FeeReportsScreen(),
              const FacultyProfileScreen(),
            ],
          ),
          // Liquid Glass Navbar
          Align(
            alignment: Alignment.bottomCenter,
            child: PremiumBottomNav(
              currentIndex: _currentIndex,
              primaryColor: const Color(0xFF00695C),
              onTap: (index) => setState(() => _currentIndex = index),
              items: const [
                PremiumNavItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: "Home"),
                PremiumNavItem(icon: Icons.people_outline, activeIcon: Icons.people_rounded, label: "Students"),
                PremiumNavItem(icon: Icons.receipt_long_outlined, activeIcon: Icons.receipt_long_rounded, label: "Fees"),
                PremiumNavItem(icon: Icons.person_outline, activeIcon: Icons.person_rounded, label: "Profile"),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Separate Home Tab Widget
class _FacultyHomeTab extends StatefulWidget {
  final GlobalKey<ScaffoldState> scaffoldKey;
  
  const _FacultyHomeTab({required this.scaffoldKey});

  @override
  State<_FacultyHomeTab> createState() => _FacultyHomeTabState();
}

class _FacultyHomeTabState extends State<_FacultyHomeTab> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  String _userName = "Faculty";
  String? _department;
  int _activityLimit = 5; // Pagination for recent activity

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
  }

  Future<void> _loadUserInfo() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final doc = await _db.collection('faculty').doc(uid).get();
    if (doc.exists && mounted) {
      setState(() {
        _userName = doc.data()?['name'] ?? "Faculty";
        _department = doc.data()?['department'];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return CustomScrollView(
      slivers: [
        // Premium Gradient Header
        SliverAppBar(
          expandedHeight: 200,
          floating: false,
          pinned: true,
          backgroundColor: const Color(0xFF00695C),
          leading: IconButton(
            icon: const Icon(Icons.menu_rounded, color: Colors.white),
            onPressed: () => widget.scaffoldKey.currentState?.openDrawer(),
          ),
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF00695C), Color(0xFF00897B), Color(0xFF26A69A)],
                ),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.school_rounded, color: Colors.white, size: 14),
                                const SizedBox(width: 6),
                                Text(
                                  "Faculty",
                                  style: GoogleFonts.outfit(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                          if (_department != null) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                _department!,
                                style: GoogleFonts.outfit(color: Colors.white70, fontSize: 11),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        "Welcome back,",
                        style: GoogleFonts.outfit(fontSize: 14, color: Colors.white70),
                      ),
                      Text(
                        _userName,
                        style: GoogleFonts.outfit(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.notifications_outlined, color: Colors.white),
              onPressed: () {},
            ),
          ],
        ),

        // Stats Cards
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF00897B), Color(0xFF4DB6AC)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF00897B).withOpacity(0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(child: _buildStatItem("Students", Icons.people_rounded, user)),
                  Container(width: 1, height: 50, color: Colors.white24),
                  Expanded(child: _buildPendingLeavesItem(user)),
                ],
              ),
            ),
          ),
        ),

        // Notice Board Section
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: const NoticeBoardWidget(),
          ),
        ),

        // Quick Actions
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Quick Actions",
                  style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey.shade800),
                ),
                const SizedBox(height: 16),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 3,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.85,
                  children: [
                    _actionCard("Leave\nRequests", Icons.event_note_rounded, const Color(0xFF43A047),
                        () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FacultyLeaveApprovalScreen()))),
                    _actionCard("Task\nManager", Icons.assignment_rounded, const Color(0xFF5C6BC0),
                        () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AssignTaskScreen()))),
                    _actionCard("Post\nNotice", Icons.campaign_rounded, const Color(0xFFE53935),
                        () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NoticePostScreen()))),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Recent Activity
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 120),
            child: const RecentActivityWidget(),
          ),
        ),
      ],
    );
  }

  Widget _buildStatItem(String label, IconData icon, User? user) {
    return StreamBuilder<DocumentSnapshot>(
      stream: _db.collection('faculty').doc(user?.uid).snapshots(),
      builder: (context, facultySnap) {
        if (!facultySnap.hasData) {
          return _statItemUI(label, null, icon);
        }
        final facultyData = facultySnap.data?.data() as Map<String, dynamic>?;
        final dept = facultyData?['department'] as String?;

        if (dept == null) return _statItemUI(label, null, icon);

        return StreamBuilder<QuerySnapshot>(
          stream: _db.collection('students').snapshots(),
          builder: (context, snap) {
            if (!snap.hasData) return _statItemUI(label, null, icon);
            final count = snap.data!.docs.where((doc) {
              final docDept = (doc.data() as Map<String, dynamic>)['department']?.toString().toLowerCase() ?? '';
              return docDept == dept.toLowerCase();
            }).length;
            return _statItemUI(label, count, icon);
          },
        );
      },
    );
  }

  Widget _statItemUI(String label, int? value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 28),
        const SizedBox(height: 8),
        value != null
            ? AnimatedCounter(
                endValue: value,
                duration: const Duration(milliseconds: 1500),
                style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
              )
            : Text("...", style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
        Text(label, style: GoogleFonts.outfit(fontSize: 12, color: Colors.white70)),
      ],
    );
  }

  Widget _buildPendingLeavesItem(User? user) {
    return StreamBuilder<DocumentSnapshot>(
      stream: _db.collection('faculty').doc(user?.uid).snapshots(),
      builder: (context, facultySnap) {
        if (!facultySnap.hasData) return _statItemUI("Pending Leaves", null, Icons.pending_actions_rounded);
        final facultyData = facultySnap.data?.data() as Map<String, dynamic>?;
        final dept = facultyData?['department'] as String?;

        if (dept == null) return _statItemUI("Pending Leaves", 0, Icons.pending_actions_rounded);

        return StreamBuilder<QuerySnapshot>(
          stream: _db.collectionGroup('leave_requests').where('status', isEqualTo: 'pending').snapshots(),
          builder: (context, snap) {
            if (!snap.hasData) return _statItemUI("Pending Leaves", null, Icons.pending_actions_rounded);
            final count = snap.data!.docs.where((doc) {
              final docDept = (doc.data() as Map<String, dynamic>)['department']?.toString().toLowerCase() ?? '';
              return docDept == dept.toLowerCase();
            }).length;
            return _statItemUI("Pending Leaves", count, Icons.pending_actions_rounded);
          },
        );
      },
    );
  }

  Widget _actionCard(String title, IconData icon, Color color, VoidCallback onTap) {
    return Material(
      color: const Color(0xFFE8EDF2),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            // Claymorphism base
            color: const Color(0xFFE8EDF2),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              // Outer shadow (bottom-right) - darker
              BoxShadow(
                color: Colors.black.withOpacity(0.12),
                blurRadius: 12,
                offset: const Offset(5, 5),
              ),
              // Outer highlight (top-left) - lighter
              BoxShadow(
                color: Colors.white.withOpacity(0.3),
                blurRadius: 12,
                offset: const Offset(-5, -5),
              ),
            ],
            // Inner gradient for depth
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withOpacity(0.15),
                const Color(0xFFE8EDF2),
                Colors.black.withOpacity(0.02),
              ],
              stops: const [0.0, 0.4, 1.0],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade800),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentActivityList(User? user) {
    return StreamBuilder<QuerySnapshot>(
      stream: _db.collection('audit_logs').orderBy('timestamp', descending: true).limit(50).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Skeleton(height: 120, width: double.infinity, borderRadius: 16);
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              // Claymorphism
              color: const Color(0xFFE8EDF2),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 12, offset: const Offset(5, 5)),
                BoxShadow(color: Colors.white.withOpacity(0.2), blurRadius: 12, offset: const Offset(-1, -1)),
              ],
              
            ),
            child: Center(
              child: Text("No recent activity", style: GoogleFonts.outfit(color: Colors.grey.shade500)),
            ),
          );
        }
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            // Claymorphism
            color: const Color(0xFFE8EDF2),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 12, offset: const Offset(5, 5)),
              BoxShadow(color: Colors.white.withOpacity(0.3), blurRadius: 12, offset: const Offset(-5, -5)),
            ],
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.white.withOpacity(0.15), const Color(0xFFE8EDF2), Colors.black.withOpacity(0.02)],
              stops: const [0.0, 0.4, 1.0],
            ),
          ),
          child: Column(
            children: [
              ...snapshot.data!.docs.take(_activityLimit).toList().asMap().entries.map((entry) {
                final index = entry.key;
                final doc = entry.value;
                final data = doc.data() as Map<String, dynamic>;
                final action = data['action'] ?? 'Action';
                final details = data['details'] ?? data['studentName'] ?? data['target'] ?? data['description'] ?? '';
                final user = data['userName'] ?? data['performedBy'] ?? data['user'] ?? '';
                final studentName = data['studentName'] ?? data['targetName'] ?? '';
                final timestamp = (data['timestamp'] as Timestamp?)?.toDate();
                final timeStr = timestamp != null 
                    ? DateFormat('MMM d, h:mm a').format(timestamp) 
                    : '';
                
                // Build a meaningful display string
                String displayDetails = '';
                if (studentName.toString().isNotEmpty) {
                  displayDetails = studentName.toString();
                } else if (details.toString().isNotEmpty) {
                  displayDetails = details.toString();
                }
                
                return AnimatedListItem(
                  index: index,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: _getLogColor(action).withOpacity(0.15),
                          child: Icon(_getLogIcon(action), color: _getLogColor(action), size: 18),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Line 1: Action with user
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      user.toString().isNotEmpty ? "$action by $user" : action,
                                      style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.grey.shade800),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Text(
                                    timeStr,
                                    style: GoogleFonts.outfit(fontSize: 11, color: Colors.grey.shade400),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              // Line 2: Details
                              if (displayDetails.isNotEmpty)
                                Text(
                                  displayDetails,
                                  style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              // Load More Button
              if (snapshot.data!.docs.length > _activityLimit)
                Center(
                  child: LoadMoreButton(
                    onPressed: () {
                      setState(() => _activityLimit += 3);
                    },
                    text: "Load More (${snapshot.data!.docs.length - _activityLimit} more)",
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  IconData _getLogIcon(String action) {
    if (action.toLowerCase().contains('leave')) return Icons.event_note_rounded;
    if (action.toLowerCase().contains('student')) return Icons.person_rounded;
    if (action.toLowerCase().contains('task')) return Icons.assignment_rounded;
    if (action.toLowerCase().contains('notice')) return Icons.campaign_rounded;
    if (action.toLowerCase().contains('fee')) return Icons.receipt_long_rounded;
    return Icons.history_rounded;
  }

  Color _getLogColor(String action) {
    if (action.toLowerCase().contains('leave')) return const Color(0xFF43A047);
    if (action.toLowerCase().contains('student')) return const Color(0xFF1E88E5);
    if (action.toLowerCase().contains('task')) return const Color(0xFF5C6BC0);
    if (action.toLowerCase().contains('notice')) return const Color(0xFFE53935);
    if (action.toLowerCase().contains('fee')) return const Color(0xFFFF9800);
    return const Color(0xFF00897B);
  }
}
