import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:new_app/screens/student/co_curr_act_screen.dart';
import 'package:new_app/screens/student/resumebuilder_screen.dart';
import 'package:new_app/screens/student/student_details_screen.dart';
import 'package:new_app/screens/student/attendance_screen.dart';
import 'package:new_app/screens/student/semester_marks_screen.dart';
import 'package:new_app/screens/student/student_leaverequest_screen.dart';
import 'package:new_app/screens/student/uploaddocuments_screen.dart';
import 'package:new_app/screens/student/class_advisor_screen.dart'; // New
import '../../models/student_model.dart';
import 'package:new_app/screens/student/academic_performance_screen.dart';
import 'package:new_app/screens/student/performance_appraisal_screen.dart';
import 'package:new_app/screens/student/counseling_report_screen.dart';
import 'package:new_app/screens/student/parents_meeting_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';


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

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Container(
        color: Colors.white,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            UserAccountsDrawerHeader(
              decoration: const BoxDecoration(
                color: Colors.blueAccent,
                borderRadius: BorderRadius.only(
                  bottomRight: Radius.circular(30),
                ),
              ),
              currentAccountPicture: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: CircleAvatar(
                  backgroundColor: Colors.white.withOpacity(0.9),
                  foregroundImage: _decodePhoto(student?.photo) != null
                      ? MemoryImage(_decodePhoto(student!.photo)!)
                      : null,
                  child: const Icon(Icons.person, size: 40, color: Colors.blueAccent),
                ),
              ),
              accountName: Text(
                student?.name ?? "Guest Student",
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              accountEmail: Text(
                student?.email ?? FirebaseAuth.instance.currentUser?.email ?? "",
                style: const TextStyle(color: Colors.white70),
              ),
            ),

            const SizedBox(height: 8),

            _buildSectionTitle("ACADEMIC"),
            _buildDrawerItem(
              context,
              title: "Personal Profile",
              icon: Icons.person_outline,
              color: Colors.blue,
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentDetailsForm())).then((v) {
                  if (v == true) onRefresh();
                });
              },
            ),
            
            _buildDrawerItem(
              context,
              title: "Academic Performance",
              icon: Icons.auto_graph_outlined,
              color: Colors.teal,
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => AcademicPerformanceScreen(studentId: uid)));
              },
            ),

            _buildDrawerItem(
              context,
              title: "Semester CGPA",
              icon: Icons.workspace_premium_outlined,
              color: Colors.orange,
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const SemesterScreen(semesterName: "Semester 1")));
              },
            ),

            _buildDrawerItem(
              context,
              title: "Performance Appraisal",
              icon: Icons.assessment_outlined,
              color: Colors.indigo,
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const PerformanceAppraisalScreen()));
              },
            ),

            const Divider(indent: 20, endIndent: 20, height: 30),
            _buildSectionTitle("CAREER & UTILITIES"),
            
            _buildDrawerItem(
              context,
              title: "Resume Builder",
              icon: Icons.description_outlined,
              color: Colors.redAccent,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ResumeBuilderScreen())),
            ),
            _buildDrawerItem(
              context,
              title: "Co-curricular Acts",
              icon: Icons.star_outline,
              color: Colors.amber,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CoCurricularScreen())),
            ),

            const Divider(indent: 20, endIndent: 20, height: 30),
            _buildSectionTitle("ADMINISTRATIVE"),

            _buildExpansionTile(
              context,
              title: "Documents",
              icon: Icons.folder_open_outlined,
              color: Colors.indigo,
              children: List.generate(8, (index) {
                int sem = index + 1;
                return _buildSubTile(context, "Semester $sem", () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentTaskScreen()));
                });
              }),
            ),

            _buildDrawerItem(
              context,
              title: "Leave Management",
              icon: Icons.history_edu_outlined,
              color: Colors.green,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentLeaveRequestScreen())),
            ),
            _buildDrawerItem(
              context,
              title: "Class Advisors",
              icon: Icons.supervisor_account_outlined,
              color: Colors.brown,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ClassAdvisorScreen(studentData: student?.toMap() ?? {}, studentId: uid))),
            ),

            const Divider(indent: 20, endIndent: 20, height: 30),
            _buildSectionTitle("REPORTS"),
            _buildDrawerItem(
              context,
              title: "Counselling Report",
              icon: Icons.forum_outlined,
              color: Colors.teal,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CounsellingReportScreen())),
            ),
            _buildDrawerItem(
              context,
              title: "Parents Meeting Report",
              icon: Icons.people_outline,
              color: Colors.blueGrey,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ParentsMeetingReportScreen())),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.grey[600],
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildExpansionTile(BuildContext context, {required String title, required IconData icon, required Color color, required List<Widget> children}) {
    return ExpansionTile(
      leading: Icon(icon, color: color),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15)),
      iconColor: color,
      tilePadding: const EdgeInsets.symmetric(horizontal: 16),
      childrenPadding: const EdgeInsets.only(left: 12),
      children: children,
    );
  }

  Widget _buildSubTile(BuildContext context, String title, VoidCallback onTap) {
    return ListTile(
      dense: true,
      title: Text(title, style: const TextStyle(fontSize: 14)),
      trailing: const Icon(Icons.chevron_right, size: 16),
      onTap: () {
        Navigator.pop(context);
        onTap();
      },
    );
  }

  Widget _buildDrawerItem(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Color color,
    VoidCallback? onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15)),
      trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
      onTap: () {
        Navigator.pop(context); // close drawer first
        if (onTap != null) {
          onTap();
        }
      },
    );
  }
}
