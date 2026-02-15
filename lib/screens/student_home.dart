import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:new_app/screens/authentication/login_screen.dart';
import 'package:new_app/screens/student/studenthome_drawer.dart';
import 'package:new_app/screens/student/co_curr_act_screen.dart';
import 'package:new_app/screens/student/resumebuilder_screen.dart';
import 'package:new_app/screens/student/student_details_screen.dart';
import 'package:new_app/screens/student/academic_performance_screen.dart';
import 'package:new_app/screens/student/semester_marks_screen.dart';
import 'package:new_app/screens/student/student_leaverequest_screen.dart';
import 'package:new_app/screens/student/performance_appraisal_screen.dart';

import 'package:new_app/screens/student/uploaddocuments_screen.dart';
import 'package:new_app/widgets/performance_statistics.dart';
import 'package:new_app/widgets/notice_board_widget.dart';
import 'package:new_app/widgets/premium_bottom_nav.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/student_model.dart';
import '../services/student_service.dart';
import '../services/attendance_service.dart';
import '../widgets/skeleton_loader.dart';
import '../models/task_model.dart';
import '../services/task_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class StudentHomeScreen extends StatefulWidget {
  const StudentHomeScreen({super.key});

  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen> with SingleTickerProviderStateMixin {
  final StudentService _studentService = StudentService();
  Student? _student;
  bool _isLoading = true;
  int _currentIndex = 0;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  // Auto-scroll for Quick Actions
  final ScrollController _quickActionsScrollController = ScrollController();
  Timer? _autoScrollTimer;
  bool _scrollingForward = true;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -0.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animationController, curve: Curves.easeOut));
    
    _loadStudentData();
    _startAutoScroll();
  }

  void _startAutoScroll() {
    _autoScrollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!_quickActionsScrollController.hasClients) return;
      final maxScroll = _quickActionsScrollController.position.maxScrollExtent;
      final currentScroll = _quickActionsScrollController.offset;
      
      double nextScroll;
      if (_scrollingForward) {
        nextScroll = currentScroll + 112; // card width + spacing
        if (nextScroll >= maxScroll) {
          nextScroll = maxScroll;
          _scrollingForward = false;
        }
      } else {
        nextScroll = currentScroll - 112;
        if (nextScroll <= 0) {
          nextScroll = 0;
          _scrollingForward = true;
        }
      }
      _quickActionsScrollController.animateTo(
        nextScroll,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
      );
    });
  }

  Future<void> _loadStudentData() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        print("🔍 Debug: Loading data for student ${user.uid}");
        final student = await _studentService.getStudentById(user.uid);
        
        if (student != null) {
          setState(() {
            _student = student;
          });
          _animationController.forward(); // Start animation when data loads
          print("✅ Debug: Student profile loaded: ${student.name}");
        } else {
          print("⚠️ Debug: No student profile doc found in Firestore for UID: ${user.uid}");
        }

        setState(() => _isLoading = false);
      } else {
        print("⚠️ Debug: No current user authenticated.");
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
      print("❌ Debug: Global Error in _loadStudentData: $e");
    }
  }

  String _getGreeting() {
    var hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  Uint8List? _decodePhoto(String? photo) {
    if (photo == null || photo.isEmpty) return null;
    try {
      // Handle prefix if present (e.g. data:image/png;base64,...)
      String cleanBase64 = photo.contains(',') ? photo.split(',').last : photo;
      return base64Decode(cleanBase64.trim());
    } catch (e) {
      print("❌ Error decoding photo: $e");
      return null;
    }
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _quickActionsScrollController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      // Full-screen gradient: yellow top to white bottom
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFEB3B), Color(0xFFFFFFFF)],
          stops: [0.0, 0.72],
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        drawer: StudentHomeDrawer(
          student: _student,
          onRefresh: _loadStudentData,
          uid: FirebaseAuth.instance.currentUser?.uid ?? '',
        ),
        bottomNavigationBar: PremiumBottomNav(
          currentIndex: _currentIndex,
          primaryColor: const Color(0xFFF9A825),
          onTap: (index) => setState(() => _currentIndex = index),
          items: [
            PremiumNavItem(icon: Icons.home_outlined, activeIcon: Icons.home, label: "Home"),
            PremiumNavItem(icon: Icons.auto_graph_outlined, activeIcon: Icons.auto_graph, label: "Academic"),
            PremiumNavItem(icon: Icons.workspace_premium_outlined, activeIcon: Icons.workspace_premium, label: "Appraisal"),
            PremiumNavItem(icon: Icons.person_outline, activeIcon: Icons.person, label: "Profile"),
          ],
        ),
        body: _isLoading
            ? _buildSkeletonView()
            : _student == null
                ? _buildNoDataView()
                : _buildCurrentView(),
      ),
    );
  }

  Widget _buildCurrentView() {
    switch (_currentIndex) {
      case 0:
        return _buildHomeView();
      case 1:
        return AcademicPerformanceScreen(studentId: FirebaseAuth.instance.currentUser!.uid);
      case 2:
        return const PerformanceAppraisalScreen();
      case 3:
        return const StudentDetailsForm();
      default:
        return _buildHomeView();
    }
  }

  Widget _buildHomeView() {
    return CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // Transparent SliverAppBar with Welcome Widget
          SliverAppBar(
            expandedHeight: 200,
            floating: false,
            pinned: true,
            backgroundColor: const Color(0xFFFFEB3B),
            flexibleSpace: FlexibleSpaceBar(
              background: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: SlideTransition(
                    position: _slideAnimation,
                    child: FadeTransition(
                      opacity: _fadeAnimation,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.08),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.school_rounded, color: Colors.brown.shade800, size: 14),
                                    const SizedBox(width: 6),
                                    Text(
                                      "Student",
                                      style: GoogleFonts.outfit(color: Colors.brown.shade800, fontSize: 12, fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _getGreeting(),
                            style: GoogleFonts.outfit(fontSize: 14, color: Colors.black54),
                          ),
                          Text(
                            _student!.name,
                            style: GoogleFonts.outfit(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            iconTheme: const IconThemeData(color: Colors.black87),
            actions: [
              IconButton(
                icon: const Icon(Icons.logout_rounded, color: Colors.black87),
                onPressed: () async {
                  await FirebaseAuth.instance.signOut();
                  if (mounted) Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
                },
              ),
            ],
          ),

          // Profile Completion Alert
          SliverToBoxAdapter(child: _buildProfileCompletionAlert()),

          // Pending Task Alert
          SliverToBoxAdapter(child: _buildPendingTaskAlert()),

          // Performance Statistics
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 10),
              child: PerformanceStatistics(key: ValueKey("stats_${_student?.name}_${DateTime.now().second}")),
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
                    height: 130,
                    child: ListView(
                      controller: _quickActionsScrollController,
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      children: [
                        _buildActionCard("Personal Info", Icons.person_outline, Colors.blue,
                            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentDetailsForm())).then((_) => _loadStudentData())),
                        const SizedBox(width: 12),
                        _buildActionCard("Academic", Icons.auto_graph_outlined, Colors.teal,
                            () => Navigator.push(context, MaterialPageRoute(builder: (_) => AcademicPerformanceScreen(studentId: FirebaseAuth.instance.currentUser!.uid)))),
                        const SizedBox(width: 12),
                        _buildActionCard("Semester", Icons.workspace_premium_outlined, Colors.orange,
                            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SemesterScreen(semesterName: "Semester 1")))),
                        const SizedBox(width: 12),
                        _buildActionCard("Resume", Icons.description_outlined, Colors.redAccent,
                            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ResumeBuilderScreen()))),
                        const SizedBox(width: 12),
                        _buildActionCard("Leave Mgmt", Icons.history_edu_outlined, Colors.indigo,
                            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentLeaveRequestScreen()))),
                        const SizedBox(width: 12),
                        _buildActionCard("Documents", Icons.folder_shared_outlined, Colors.amber.shade700,
                            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentTaskScreen()))),
                        const SizedBox(width: 12),
                        _buildActionCard("Appraisal", Icons.assessment_outlined, Colors.deepPurple,
                            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PerformanceAppraisalScreen()))),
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
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(12),
                    child: NoticeBoardWidget(
                      userRole: 'Student',
                      userDept: _student?.department,
                      userYear: _student?.currentYearString,
                    ),
                  ),
                ],
              ),
            ),
          ),

          

          const SliverToBoxAdapter(child: SizedBox(height: 30)),
        ],
    );
  }

  Widget _buildActionCard(String title, IconData icon, Color color, VoidCallback onTap) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 100,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.grey.shade800),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSkeletonView() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Skeleton
          Container(
            height: 200,
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFF57F17), Color(0xFFF9A825)],
              ),
            ),
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                const Skeleton(height: 80, width: 80, borderRadius: 40),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Skeleton(height: 16, width: 100),
                      const SizedBox(height: 8),
                      const Skeleton(height: 24, width: 180),
                      const SizedBox(height: 8),
                      const Skeleton(height: 12, width: 80),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          // Stats Skeleton
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Skeleton(height: 180, width: double.infinity, borderRadius: 20),
          ),
          const SizedBox(height: 24),
          // Notice Board Skeleton
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: List.generate(3, (index) => const SkeletonListTile()),
            ),
          ),
          const SizedBox(height: 24),
          // Actions Skeleton
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SizedBox(
              height: 125,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: List.generate(4, (index) => Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: const Skeleton(height: 125, width: 100, borderRadius: 16),
                )),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoDataView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 80, color: Colors.redAccent),
          const SizedBox(height: 16),
          const Text(
            "Profile Not Completed",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            "Please fill in your details to view the dashboard",
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const StudentDetailsForm()),
            ).then((_) => _loadStudentData()),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF9A825),
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text("Go to Profile", style: TextStyle(color: Colors.white),),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileCompletionAlert() {
    if (_student == null || _student!.isProfileComplete) return const SizedBox();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const StudentDetailsForm()),
        ).then((_) => _loadStudentData()),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.orange.shade50, Colors.orange.shade100],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.orange.shade300, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.orange.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.shade700,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Profile Incomplete",
                      style: GoogleFonts.outfit(
                        color: Colors.orange.shade900,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Please fill your personal details to complete your registration.",
                      style: GoogleFonts.outfit(
                        color: Colors.orange.shade800,
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded, color: Colors.orange.shade700, size: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPendingTaskAlert() {
    final taskService = TaskService();
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _student == null) return const SizedBox();

    return StreamBuilder<List<Task>>(
      stream: taskService.getTasksForStudent(user.uid, _student!.department, _student!.currentYearString),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.isEmpty) return const SizedBox();

        return FutureBuilder<List<Task>>(
          future: _getFilteredPendingTasks(snapshot.data!, user.uid),
          builder: (context, pendingSnap) {
            if (!pendingSnap.hasData || pendingSnap.data!.isEmpty) return const SizedBox();
            
            final pendingCount = pendingSnap.data!.length;

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: InkWell(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentTaskScreen())),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.assignment_late, color: Colors.red.shade700, size: 28),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Pending Tasks ($pendingCount)",
                              style: TextStyle(color: Colors.red.shade900, fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            const Text("You have new assignments to complete", style: TextStyle(color: Colors.red, fontSize: 12)),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right, color: Colors.red.shade700),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<List<Task>> _getFilteredPendingTasks(List<Task> tasks, String uid) async {
    final List<Task> pending = [];
    for (var task in tasks) {
      final response = await FirebaseFirestore.instance
          .collection('task_responses')
          .where('taskId', isEqualTo: task.id)
          .where('studentId', isEqualTo: uid)
          .get();
      
      if (response.docs.isEmpty) {
        pending.add(task);
      } else {
        final status = response.docs.first.data()['status'];
        if (status != 'done' && status != 'verified') {
          pending.add(task);
        }
      }
    }
    return pending;
  }
}
