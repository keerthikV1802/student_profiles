import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'principal_home_drawer.dart';
import 'principal_profile_screen.dart';
import 'notice_post_screen.dart';
import 'create_admin_screen.dart';
import '../widgets/animated_counter.dart';
import '../widgets/notice_board_widget.dart';
import '../widgets/recent_activity_widget.dart';
import '../widgets/skeleton_loader.dart';
import 'administrative_leaves_screen.dart';

class PrincipalHome extends StatefulWidget {
  const PrincipalHome({super.key});

  @override
  State<PrincipalHome> createState() => _PrincipalHomeState();
}

class _PrincipalHomeState extends State<PrincipalHome> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  String _userName = "Principal";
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

    final doc = await _db.collection('users').doc(uid).get();
    if (doc.exists && mounted) {
      setState(() {
        _userName = doc.data()?['name'] ?? "Principal";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      drawer: const PrincipalHomeDrawer(),
      body: CustomScrollView(
        slivers: [
          // Premium Gradient Header - Most Premium Look
          SliverAppBar(
            expandedHeight: 220,
            floating: false,
            pinned: true,
            backgroundColor: const Color(0xFF1A237E),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF0D1B4C), Color(0xFF1A237E), Color(0xFF283593)],
                  ),
                ),
                child: Stack(
                  children: [
                    // Decorative elements
                    Positioned(
                      top: -50,
                      right: -50,
                      child: Container(
                        width: 200,
                        height: 200,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.05),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: -30,
                      left: -30,
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.03),
                        ),
                      ),
                    ),
                    // Content
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [Colors.amber.shade600, Colors.amber.shade400],
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.amber.withOpacity(0.3),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.workspace_premium_rounded, color: Colors.white, size: 16),
                                      const SizedBox(width: 6),
                                      Text(
                                        "Principal",
                                        style: GoogleFonts.outfit(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              "College Administration",
                              style: GoogleFonts.outfit(fontSize: 13, color: Colors.white54, letterSpacing: 1.5),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _userName,
                              style: GoogleFonts.outfit(
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.logout_rounded, color: Colors.white),
                onPressed: () async {
                  await FirebaseAuth.instance.signOut();
                  if (mounted) Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
                },
              ),
            ],
          ),

          // Stats Cards - 4 Cards
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1A237E), Color(0xFF3949AB)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1A237E).withOpacity(0.4),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(child: _buildDepartmentsCount()),
                    Container(width: 1, height: 50, color: Colors.white24),
                    Expanded(child: _buildFacultyCount()),
                    Container(width: 1, height: 50, color: Colors.white24),
                    Expanded(child: _buildStudentsCount()),
                    Container(width: 1, height: 50, color: Colors.white24),
                    Expanded(child: _buildPendingLeavesCount()),
                  ],
                ),
              ),
            ),
          ),

          // Quick Actions - Horizontal Carousel
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 27),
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
                        _actionCard("Leave Approvals", Icons.approval_rounded, const Color(0xFF1A237E),
                            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdministrativeLeavesScreen()))),
                        const SizedBox(width: 12),
                        _actionCard("Post Notice", Icons.campaign_rounded, const Color(0xFFE53935),
                            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NoticePostScreen()))),
                        const SizedBox(width: 12),
                        _actionCard("Create HOD", Icons.person_add_alt_1_rounded, const Color(0xFF00897B),
                                () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateAdminScreen()))),
                        const SizedBox(width: 12),
                        _actionCard("My Profile", Icons.account_circle_rounded, const Color(0xFF5E35B1),
                            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrincipalProfileScreen()))),
                      ],
                    ),
                  ),
                ],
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
        ],
      ),
    );
  }

  Widget _buildDepartmentsCount() {
    return StreamBuilder<QuerySnapshot>(
      stream: _db.collection('students').snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) return _statItemUI("Depts", null, Icons.business_rounded);
        final departments = <String>{};
        for (var doc in snap.data!.docs) {
          final data = doc.data() as Map<String, dynamic>;
          final dept = data['department'] as String?;
          if (dept != null && dept.isNotEmpty) departments.add(dept.toUpperCase());
        }
        return _statItemUI("Depts", departments.length, Icons.business_rounded);
      },
    );
  }

  Widget _buildFacultyCount() {
    return StreamBuilder<QuerySnapshot>(
      stream: _db.collection('faculty').snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) return _statItemUI("Faculty", null, Icons.people_outline_rounded);
        return _statItemUI("Faculty", snap.data!.docs.length, Icons.people_outline_rounded);
      },
    );
  }

  Widget _buildStudentsCount() {
    return StreamBuilder<QuerySnapshot>(
      stream: _db.collection('students').snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) return _statItemUI("Students", null, Icons.school_rounded);
        return _statItemUI("Students", snap.data!.docs.length, Icons.school_rounded);
      },
    );
  }

  Widget _buildPendingLeavesCount() {
    return StreamBuilder<QuerySnapshot>(
      stream: _db.collectionGroup('leave_requests').where('status', isEqualTo: 'pending').snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) return _statItemUI("Pending", null, Icons.pending_actions_rounded);
        return _statItemUI("Pending", snap.data!.docs.length, Icons.pending_actions_rounded);
      },
    );
  }

  Widget _statItemUI(String label, int? value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 22),
        const SizedBox(height: 6),
        value != null
            ? AnimatedCounter(
                endValue: value,
                duration: const Duration(milliseconds: 1500),
                style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
              )
            : Text("...", style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
        Text(label, style: GoogleFonts.outfit(fontSize: 9, color: Colors.white60)),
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
