import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'student/student_details_screen.dart';
import 'student/academic_performance_screen.dart';
import 'student/semester_marks_screen.dart';
import 'student/uploaddocuments_screen.dart';
import 'student/co_curr_act_screen.dart';
import 'student/counseling_report_screen.dart';
import '../widgets/skeleton_loader.dart';

class FacultyStudentDetailsScreen extends StatefulWidget {
  final String studentId;
  const FacultyStudentDetailsScreen({Key? key, required this.studentId}) : super(key: key);

  @override
  State<FacultyStudentDetailsScreen> createState() => _FacultyStudentDetailsScreenState();
}

class _FacultyStudentDetailsScreenState extends State<FacultyStudentDetailsScreen> {
  final _firestore = FirebaseFirestore.instance;
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _editingPersonal = false;
  bool _loading = false;

  Future<void> _updatePersonal() async {
    setState(() => _loading = true);
    try {
      await _firestore.collection('students').doc(widget.studentId).update({
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'phone': _phoneController.text.trim(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Student details updated')));
        setState(() => _editingPersonal = false);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Update failed: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openAcademicPerformance(String semester) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => AcademicPerformanceScreen(initialSemester: semester, studentId: widget.studentId)));
  }

  void _openSemesterMarks(String semester) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => SemesterScreen(semesterName: semester, studentId: widget.studentId)));
  }

  void _openCoCurricular() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => CoCurricularScreen(studentId: widget.studentId)));
  }

  void _openUploads(String semester) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => StudentTaskScreen(studentId: widget.studentId)));
  }

  void _openCounsellingReports() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => CounsellingReportScreen(studentId: widget.studentId)));
  }

  void _openStudentDetails() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => StudentDetailsForm(studentId: widget.studentId)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Student Overview', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.blueGrey.shade900,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(_editingPersonal ? Icons.close : Icons.edit_note_rounded, color: Colors.blue),
            onPressed: () => setState(() => _editingPersonal = !_editingPersonal),
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: _firestore.collection('students').doc(widget.studentId).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: SkeletonProfile());
          }
          if (snapshot.hasData && !snapshot.data!.exists) return const Center(child: Text('Student not found'));
          if (!snapshot.hasData) return const Center(child: SkeletonProfile());

          final data = snapshot.data!.data() as Map<String, dynamic>;
          if (!_editingPersonal) {
            _nameController.text = data['name'] ?? '';
            _emailController.text = data['email'] ?? '';
            _phoneController.text = data['phone'] ?? '';
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Student Header Card
                _buildStudentHeader(data),
                const SizedBox(height: 24),

                // 2. Quick Edit Section (if editing)
                if (_editingPersonal) ...[
                  _buildQuickEditCard(),
                  const SizedBox(height: 24),
                ],

                // 3. Main Actions Grid
                Text("MANAGEMENT SECTIONS", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey.shade500, letterSpacing: 1.2)),
                const SizedBox(height: 12),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  childAspectRatio: 1.1,
                  children: [
                    _buildManagementCard(
                      "Profile Details",
                      "View full info",
                      Icons.person_pin_rounded,
                      Colors.blue,
                      _openStudentDetails,
                    ),
                    _buildManagementCard(
                      "Academic Performance",
                      "Marks & Attendance",
                      Icons.analytics_outlined,
                      Colors.indigo,
                      () => _showSemesterPicker(context, _openAcademicPerformance),
                    ),
                    _buildManagementCard(
                      "Semester Exams",
                      "Internal/External",
                      Icons.spellcheck_rounded,
                      Colors.teal,
                      () => _showSemesterPicker(context, _openSemesterMarks),
                    ),
                    _buildManagementCard(
                      "Co-Curricular",
                      "Activities & Skills",
                      Icons.emoji_events_outlined,
                      Colors.orange,
                      _openCoCurricular,
                    ),
                    _buildManagementCard(
                      "Documents",
                      "Certificates & ID",
                      Icons.folder_copy_outlined,
                      Colors.purple,
                      () => _showSemesterPicker(context, _openUploads),
                    ),
                    _buildManagementCard(
                      "Counselling Reports",
                      "Conduct & Feedback",
                      Icons.comment_bank_outlined,
                      Colors.redAccent,
                      _openCounsellingReports,
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStudentHeader(Map<String, dynamic> data) {
    final name = data['name'] ?? '(no name)';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Row(
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(20)),
            alignment: Alignment.center,
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : '?',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.blue.shade800),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text("DEPT:", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey.shade400)),
                    const SizedBox(width: 4),
                    Text(data['department'] ?? '-', style: TextStyle(fontSize: 13, color: Colors.blueGrey.shade700)),
                    const SizedBox(width: 12),
                    Text("YEAR:", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey.shade400)),
                    const SizedBox(width: 4),
                    Text(_calculateYear(data), style: TextStyle(fontSize: 13, color: Colors.blueGrey.shade700)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(data['email'] ?? 'No email available', style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickEditCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.blue.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Edit Basic Info", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
          const SizedBox(height: 16),
          _textField(_nameController, "Name", Icons.person_outline),
          const SizedBox(height: 12),
          _textField(_emailController, "Email", Icons.email_outlined),
          const SizedBox(height: 12),
          _textField(_phoneController, "Phone", Icons.phone_outlined),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 45,
            child: ElevatedButton(
              onPressed: _loading ? null : _updatePersonal,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: _loading ? const CircularProgressIndicator(color: Colors.white) : const Text("Update Profile", style: TextStyle(color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _textField(TextEditingController controller, String label, IconData icon) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade100)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      ),
    );
  }

  Widget _buildManagementCard(String title, String subtitle, IconData icon, Color color, VoidCallback onTap) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.shade100),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: color, size: 24),
              ),
              const Spacer(),
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 2),
              Text(subtitle, style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }

  void _showSemesterPicker(BuildContext context, Function(String) onSelected) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: 20),
        children: [
          const Center(child: Text("Select Semester", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18))),
          const SizedBox(height: 10),
          ...List.generate(8, (i) {
            final sem = 'Semester ${i + 1}';
            return ListTile(
              leading: const Icon(Icons.school_outlined),
              title: Text(sem),
              onTap: () {
                Navigator.pop(context);
                onSelected(sem);
              },
            );
          }),
        ],
      ),
    );
  }

  String _calculateYear(Map<String, dynamic> data) {
    final int admissionYear = (data['admissionYear'] is int) ? data['admissionYear'] : int.tryParse(data['admissionYear']?.toString() ?? '') ?? 0;
    if (admissionYear == 0) return data['year']?.toString() ?? '-';

    final now = DateTime.now();
    int yearDiff = now.year - admissionYear;
    if (now.month < 6) yearDiff -= 1;
    int currentYear = yearDiff + 1;
    
    if (currentYear <= 0) return 'Not Started';
    if (currentYear > 4) return 'Passed Out';
    return '$currentYear';
  }
}
