import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:new_app/screens/student/co_curr_act_screen.dart';
import 'package:new_app/screens/student/resumebuilder_screen.dart';
import 'package:new_app/screens/student/student_details_screen.dart';
import 'package:new_app/screens/student/attendance_screen.dart';
import 'package:new_app/screens/student/semester_marks_screen.dart';
import 'package:new_app/screens/student/student_leaverequest_screen.dart';
import 'package:new_app/screens/student/uploaddocuments_screen.dart';
import 'package:new_app/screens/student/class_advisor_screen.dart';
import 'package:new_app/screens/student/fees_screen.dart';
import '../../models/student_model.dart';
import 'package:new_app/screens/student/academic_performance_screen.dart';
import 'package:new_app/screens/student/performance_appraisal_screen.dart';
import 'package:new_app/screens/student/counseling_report_screen.dart';
import 'package:new_app/screens/student/parents_meeting_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:new_app/screens/authentication/login_screen.dart';


class StudentHomeDrawer extends StatelessWidget {
  final Student? student;
  final VoidCallback onRefresh;
  final String uid; // callback to reload student data

  const StudentHomeDrawer({
    super.key,
    required this.student,
    required this.onRefresh,
    required this.uid,
  });

  Uint8List? _decodePhoto(String? photo) {
    if (photo == null || photo.isEmpty) return null;
    try {
      String cleanBase64 = photo.contains(',') ? photo.split(',').last : photo;
      return base64Decode(cleanBase64.trim());
    } catch (e) {
      return null;
    }
  }

  Future<void> _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    if (context.mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final photoBytes = _decodePhoto(student?.photo);

    return Drawer(
      child: Container(
        color: const Color(0xFF0D47A1),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 20),
              // Profile Avatar
              CircleAvatar(
                radius: 40,
                backgroundColor: Colors.white.withOpacity(0.2),
                foregroundImage: photoBytes != null ? MemoryImage(photoBytes) : null,
                child: photoBytes == null
                    ? Text(
                        student?.name.isNotEmpty == true ? student!.name[0].toUpperCase() : 'S',
                        style: const TextStyle(fontSize: 30, color: Colors.white, fontWeight: FontWeight.bold),
                      )
                    : null,
              ),
              const SizedBox(height: 12),
              Text(
                student?.name ?? "Guest Student",
                style: GoogleFonts.outfit(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(
                student?.department ?? "Student",
                style: GoogleFonts.outfit(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 30),

              // Scrollable menu items
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    _sectionTitle("ACADEMIC"),
                    _drawerItem(Icons.person_outline, "Personal Profile", () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentDetailsForm())).then((v) {
                        if (v == true) onRefresh();
                      });
                    }),
                    _drawerItem(Icons.auto_graph_outlined, "Academic Performance", () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(builder: (_) => AcademicPerformanceScreen(studentId: uid)));
                    }),
                    _drawerItem(Icons.workspace_premium_outlined, "Semester CGPA", () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const SemesterScreen(semesterName: "Semester 1")));
                    }),
                    _drawerItem(Icons.assessment_outlined, "Performance Appraisal", () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const PerformanceAppraisalScreen()));
                    }),

                    Divider(color: Colors.white.withOpacity(0.2), indent: 16, endIndent: 16, height: 20),
                    _sectionTitle("CAREER & UTILITIES"),
                    _drawerItem(Icons.description_outlined, "Resume Builder", () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const ResumeBuilderScreen()));
                    }),
                    _drawerItem(Icons.star_outline, "Co-curricular Acts", () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const CoCurricularScreen()));
                    }),

                    Divider(color: Colors.white.withOpacity(0.2), indent: 16, endIndent: 16, height: 20),
                    _sectionTitle("ADMINISTRATIVE"),
                    _drawerItem(Icons.folder_open_outlined, "Documents", () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentTaskScreen()));
                    }),
                    _drawerItem(Icons.history_edu_outlined, "Leave Management", () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentLeaveRequestScreen()));
                    }),
                    _drawerItem(Icons.supervisor_account_outlined, "Class Advisors", () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(builder: (_) => ClassAdvisorScreen(studentData: student?.toMap() ?? {}, studentId: uid)));
                    }),
                    _drawerItem(Icons.payment_rounded, "Fee Details", () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const FeesScreen()));
                    }),

                    Divider(color: Colors.white.withOpacity(0.2), indent: 16, endIndent: 16, height: 20),
                    _sectionTitle("REPORTS"),
                    _drawerItem(Icons.forum_outlined, "Counselling Report", () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const CounsellingReportScreen()));
                    }),
                    _drawerItem(Icons.people_outline, "Parents Meeting Report", () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const ParentsMeetingReportScreen()));
                    }),
                    const SizedBox(height: 10),
                  ],
                ),
              ),

              // Logout at bottom
              _drawerItem(Icons.logout_rounded, "Logout", () => _logout(context)),
              const SizedBox(height: 25),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 16, 4),
      child: Text(
        title,
        style: GoogleFonts.outfit(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Colors.white.withOpacity(0.6),
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _drawerItem(IconData icon, String label, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: Colors.white70),
      title: Text(label, style: GoogleFonts.outfit(color: Colors.white, fontSize: 15)),
      onTap: onTap,
      dense: true,
      visualDensity: VisualDensity.compact,
    );
  }
}
