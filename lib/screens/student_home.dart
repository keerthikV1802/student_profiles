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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: Text(
          "Dashboard",
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: false,
        backgroundColor: Colors.blueAccent,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            },
            icon: const Icon(Icons.logout, color: Colors.white),
          )
        ],
      ),
      drawer: StudentHomeDrawer(
        student: _student,
        onRefresh: _loadStudentData,
        uid: FirebaseAuth.instance.currentUser?.uid ?? '',
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, -5))
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          backgroundColor: Colors.white,
          selectedItemColor: Colors.blueAccent,
          unselectedItemColor: Colors.grey,
          type: BottomNavigationBarType.fixed,
          showSelectedLabels: true,
          showUnselectedLabels: true,
          elevation: 0,
          items: [
            const BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home), label: "Home"),
            const BottomNavigationBarItem(icon: Icon(Icons.auto_graph_outlined), activeIcon: Icon(Icons.auto_graph), label: "Academic"),
            const BottomNavigationBarItem(icon: Icon(Icons.workspace_premium_outlined), activeIcon: Icon(Icons.workspace_premium), label: "Appraisal"),
            BottomNavigationBarItem(
              icon: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _currentIndex == 3 ? Colors.blueAccent : Colors.grey,
                    width: 1.5,
                  ),
                ),
                child: CircleAvatar(
                  radius: 10,
                  backgroundColor: Colors.grey[200],
                  foregroundImage: _decodePhoto(_student?.photo) != null
                      ? MemoryImage(_decodePhoto(_student!.photo)!)
                      : null,
                  child: const Icon(Icons.person, size: 12, color: Colors.grey),
                ),
              ),
              label: "Profile",
            ),
          ],
        ),
      ),
      body: _isLoading
          ? _buildSkeletonView()
          : _student == null
              ? _buildNoDataView()
              : _buildCurrentView(),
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
    return RefreshIndicator(
      onRefresh: () async {
        await _loadStudentData();
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            _buildProfileCompletionAlert(),
            _buildPendingTaskAlert(),
            const SizedBox(height: 20),
            PerformanceStatistics(key: ValueKey("stats_${_student?.name}_${DateTime.now().second}")),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: NoticeBoardWidget(
                userRole: 'Student',
                userDept: _student?.department,
                userYear: _student?.currentYearString,
              ),
            ),
            const SizedBox(height: 20),
            _buildQuickActionsTitle(),
            _buildQuickActionsGrid(),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Colors.white,
      ),
      child: SlideTransition(
        position: _slideAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Row(
            children: [
              // Profile Icon
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.blue.shade400, Colors.blue.shade700],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blue.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.school_rounded,
                  color: Colors.white,
                  size: 32,
                ),
              ),
              const SizedBox(width: 16),
              // Text Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _getGreeting(),
                      style: GoogleFonts.outfit(
                        color: Colors.black87,
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _student!.name,
                      style: GoogleFonts.outfit(
                        color: Colors.black,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Let's manage your profile",
                      style: GoogleFonts.outfit(
                        color: Colors.black54,
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }


  Widget _buildQuickActionsTitle() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
      child: Text(
        "Quick Actions",
        style: GoogleFonts.outfit(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: const Color(0xFF1A1C1E),
        ),
      ),
    );
  }

  Widget _buildQuickActionsGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      padding: const EdgeInsets.all(20),
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      childAspectRatio: 1.1,
      children: [
        _buildActionCard(
          "Personal Info",
          Icons.person_outline,
          Colors.blue,
          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentDetailsForm())).then((_) => _loadStudentData()),
        ),
        _buildActionCard(
          "Academic Performance",
          Icons.auto_graph_outlined,
          Colors.teal,
          () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AcademicPerformanceScreen(
                studentId: FirebaseAuth.instance.currentUser!.uid,
              ),
            ),
          ),
        ),
        _buildActionCard(
          "Semester Marks", // GPA Calculation Screen
          Icons.workspace_premium_outlined,
          Colors.orange,
          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SemesterScreen(semesterName: "Semester 1"))),
        ),
        _buildActionCard(
          "Resume Builder",
          Icons.description_outlined,
          Colors.redAccent,
          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ResumeBuilderScreen())),
        ),
        _buildActionCard(
          "Leave Management",
          Icons.history_edu_outlined,
          Colors.indigo,
          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentLeaveRequestScreen())),
        ),
        _buildActionCard(
          "Documents",
          Icons.folder_shared_outlined,
          Colors.amber,
          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentTaskScreen())),
        ),
        _buildActionCard(
          "Appraisal",
          Icons.assessment_outlined,
          Colors.indigo,
          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PerformanceAppraisalScreen())),
        ),
      ],
    );
  }

  Widget _buildActionCard(String title, IconData icon, Color color, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.1),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
            border: Border.all(color: color.withOpacity(0.05), width: 1),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color.withOpacity(0.15), color.withOpacity(0.05)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1F2937),
                ),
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
              color: Colors.blueAccent,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(32),
                bottomRight: Radius.circular(32),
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
          // Actions Grid Skeleton
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 1.1,
              children: List.generate(4, (index) => const Skeleton(borderRadius: 24)),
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
              backgroundColor: Colors.blueAccent,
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

