import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'admin_home_drawer.dart';
import 'admin_profile_screen.dart';
import 'create_faculty_screen.dart';
import 'notice_post_screen.dart';
import '../widgets/animated_counter.dart';
import '../widgets/notice_board_widget.dart';
import '../widgets/recent_activity_widget.dart';
import '../widgets/skeleton_loader.dart';
import 'common/assign_task_screen.dart';
import 'administrative_leaves_screen.dart';

class AdminHome extends StatefulWidget {
  const AdminHome({super.key});

  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  String _userName = "HOD";
  String? _department;
  // Auto-scroll for Quick Actions
  final ScrollController _quickActionsScrollController = ScrollController();
  Timer? _autoScrollTimer;
  bool _scrollingForward = true;

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
    _startAutoScroll();
  }

  void _startAutoScroll() {
    _autoScrollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!_quickActionsScrollController.hasClients) return;
      final maxScroll = _quickActionsScrollController.position.maxScrollExtent;
      final currentScroll = _quickActionsScrollController.offset;
      double nextScroll;
      if (_scrollingForward) {
        nextScroll = currentScroll + 112;
        if (nextScroll >= maxScroll) { nextScroll = maxScroll; _scrollingForward = false; }
      } else {
        nextScroll = currentScroll - 112;
        if (nextScroll <= 0) { nextScroll = 0; _scrollingForward = true; }
      }
      _quickActionsScrollController.animateTo(nextScroll, duration: const Duration(milliseconds: 600), curve: Curves.easeInOut);
    });
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _quickActionsScrollController.dispose();
    super.dispose();
  }

  Future<void> _loadUserInfo() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final doc = await _db.collection('hod').doc(uid).get();
    if (doc.exists && mounted) {
      setState(() {
        _userName = doc.data()?['name'] ?? "HOD";
        _department = doc.data()?['department'];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      drawer: const AdminHomeDrawer(),
      body: CustomScrollView(
        slivers: [
          // Premium Gradient Header
          SliverAppBar(
            expandedHeight: 200,
            floating: false,
            pinned: true,
            backgroundColor: const Color(0xFF4527A0),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF4527A0), Color(0xFF5E35B1), Color(0xFF7E57C2)],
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
                                  const Icon(Icons.admin_panel_settings_rounded, color: Colors.white, size: 14),
                                  const SizedBox(width: 6),
                                  Text(
                                    "Head of Department",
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
                icon: const Icon(Icons.person_outline_rounded, color: Colors.white),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AdminProfileScreen())),
              ),
              IconButton(
                icon: const Icon(Icons.logout_rounded, color: Colors.white),
                onPressed: () async {
                  await FirebaseAuth.instance.signOut();
                  if (mounted) Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
                },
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
                    colors: [Color(0xFF5E35B1), Color(0xFF9575CD)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF5E35B1).withOpacity(0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(child: _buildFacultyCountItem()),
                    Container(width: 1, height: 50, color: Colors.white24),
                    Expanded(child: _buildStudentCountItem()),
                    Container(width: 1, height: 50, color: Colors.white24),
                    Expanded(child: _buildPendingLeavesItem()),
                  ],
                ),
              ),
            ),
          ),

          
          // Notice Board Section
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Notice Board",
                    style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey.shade800),
                  ),
                  const SizedBox(height: 12),
                  const NoticeBoardWidget(),
                ],
              ),
            ),
          ),

          // Recent Activity
          SliverToBoxAdapter(
            child: const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: RecentActivityWidget(),
            ),
          ),
          // Quick Actions - Horizontal Carousel
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Quick Actions",
                    style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey.shade800),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 125,
                    child: ListView(
                      controller: _quickActionsScrollController,
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      children: [
                        _actionCard("Add Faculty", Icons.person_add_alt_rounded, const Color(0xFF5E35B1),
                            () => Navigator.push(context, MaterialPageRoute(builder: (_) => CreateFacultyScreen(restrictedDepartment: _department)))),
                        const SizedBox(width: 12),
                        _actionCard("Leave Mgmt", Icons.event_available_rounded, const Color(0xFF43A047),
                            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdministrativeLeavesScreen()))),
                        const SizedBox(width: 12),
                        _actionCard("Assign Task", Icons.assignment_add, const Color(0xFF5C6BC0),
                            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AssignTaskScreen()))),
                        const SizedBox(width: 12),
                        _actionCard("Manage Tasks", Icons.checklist_rounded, const Color(0xFFEF6C00),
                            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AssignTaskScreen(initialIndex: 1)))),
                        const SizedBox(width: 12),
                        _actionCard("Post Notice", Icons.campaign_rounded, const Color(0xFFE53935),
                            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NoticePostScreen()))),
                        const SizedBox(width: 12),
                        _actionCard("My Profile", Icons.account_circle_rounded, const Color(0xFF00897B),
                            () => Navigator.push(context, MaterialPageRoute(builder: (_) => AdminProfileScreen()))),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFacultyCountItem() {
    if (_department == null) return _statItemUI("Faculty", null, Icons.people_alt_rounded);
    
    return StreamBuilder<QuerySnapshot>(
      stream: _db.collection('faculty').snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) return _statItemUI("Faculty", null, Icons.people_alt_rounded);
        final count = snap.data!.docs.where((doc) {
          final docDept = (doc.data() as Map<String, dynamic>)['department']?.toString().toLowerCase() ?? '';
          return docDept == _department!.toLowerCase();
        }).length;
        return _statItemUI("Faculty", count, Icons.people_alt_rounded);
      },
    );
  }

  Widget _buildStudentCountItem() {
    if (_department == null) return _statItemUI("Students", null, Icons.school_rounded);
    
    return StreamBuilder<QuerySnapshot>(
      stream: _db.collection('students').snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) return _statItemUI("Students", null, Icons.school_rounded);
        final count = snap.data!.docs.where((doc) {
          final docDept = (doc.data() as Map<String, dynamic>)['department']?.toString().toLowerCase() ?? '';
          return docDept == _department!.toLowerCase();
        }).length;
        return _statItemUI("Students", count, Icons.school_rounded);
      },
    );
  }

  Widget _buildPendingLeavesItem() {
    if (_department == null) return _statItemUI("Pending", 0, Icons.pending_actions_rounded);
    
    return StreamBuilder<QuerySnapshot>(
      stream: _db.collectionGroup('leave_requests').where('status', isEqualTo: 'pending').snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) return _statItemUI("Pending", null, Icons.pending_actions_rounded);
        final count = snap.data!.docs.where((doc) {
          final docDept = (doc.data() as Map<String, dynamic>)['department']?.toString().toLowerCase() ?? '';
          return docDept == _department!.toLowerCase();
        }).length;
        return _statItemUI("Pending", count, Icons.pending_actions_rounded);
      },
    );
  }

  Widget _statItemUI(String label, int? value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 24),
        const SizedBox(height: 6),
        value != null
            ? AnimatedCounter(
                endValue: value,
                duration: const Duration(milliseconds: 1500),
                style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
              )
            : Text("...", style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
        Text(label, style: GoogleFonts.outfit(fontSize: 10, color: Colors.white70)),
      ],
    );
  }

  Widget _actionCard(String title, IconData icon, Color color, VoidCallback onTap) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 100,
          height: 125,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: Text(
                  title,
                  style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.grey.shade800),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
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
}
