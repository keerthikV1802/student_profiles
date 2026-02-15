import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/academic_performance_model.dart';
import '../../services/log_audit.dart';
import '../../widgets/skeleton_loader.dart';

class AcademicPerformanceScreen extends StatefulWidget {
  final String? initialSemester;
  final String studentId;

  const AcademicPerformanceScreen({
    super.key,
    this.initialSemester,
    required this.studentId,
  });

  @override
  State<AcademicPerformanceScreen> createState() => _AcademicPerformanceScreenState();
}

class _AcademicPerformanceScreenState extends State<AcademicPerformanceScreen> {
  final _firestore = FirebaseFirestore.instance;
  bool isFacultyOrAdmin = false;
  late String _selectedSemester;
  final List<String> _semesters = List.generate(8, (i) => "Semester ${i + 1}");

  @override
  void initState() {
    super.initState();
    _selectedSemester = widget.initialSemester ?? "Semester 1";
    _checkRole();
  }

  Future<void> _checkRole() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final userDoc = await _firestore.collection('users').doc(uid).get();
    if (userDoc.exists) {
      final role = userDoc['role'];
      if (role == 'faculty' || role == 'admin') {
        setState(() => isFacultyOrAdmin = true);
      }
    }
  }

  void _showEntryDialog([AcademicPerformance? existingEntry]) {
    final subjectController = TextEditingController(text: existingEntry?.subjectName ?? "");
    final facultyController = TextEditingController(text: existingEntry?.facultyName ?? "");
    final ut1Controller = TextEditingController(text: existingEntry?.ut1.toString() ?? "0");
    final ut2Controller = TextEditingController(text: existingEntry?.ut2.toString() ?? "0");
    final ut3Controller = TextEditingController(text: existingEntry?.ut3.toString() ?? "0");
    final ut4Controller = TextEditingController(text: existingEntry?.ut4.toString() ?? "0");
    final ut5Controller = TextEditingController(text: existingEntry?.ut5.toString() ?? "0");
    final seminarController = TextEditingController(text: existingEntry?.seminar.toString() ?? "0");
    final caseStudyController = TextEditingController(text: existingEntry?.caseStudy.toString() ?? "0");
    final miniProjectController = TextEditingController(text: existingEntry?.miniProject.toString() ?? "0");
    final attdController = TextEditingController(text: existingEntry?.attendancePercentage.toString() ?? "0");
    
    // For "Add", we allow picking the semester if they want to change it.
    String dialogSemester = _selectedSemester;

    showDialog(
      context: context,
      builder: (context) {
        final messenger = ScaffoldMessenger.of(context);
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(existingEntry == null ? "Add Subject Performance" : "Edit Subject Performance"),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (existingEntry == null)
                      DropdownButtonFormField<String>(
                        value: dialogSemester,
                        items: _semesters.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                        onChanged: (val) {
                          setDialogState(() => dialogSemester = val!);
                        },
                        decoration: const InputDecoration(labelText: "Semester"),
                      ),
                    TextField(
                      controller: subjectController,
                      decoration: const InputDecoration(labelText: "Subject Name"),
                    ),
                    TextField(
                      controller: facultyController,
                      decoration: const InputDecoration(labelText: "Faculty Name"),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: ut1Controller,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: "UT-1"),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: ut2Controller,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: "UT-2"),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: ut3Controller,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: "UT-3"),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: ut4Controller,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: "UT-4"),
                          ),
                        ),
                      ],
                    ),
                    TextField(
                      controller: ut5Controller,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: "UT-5"),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: seminarController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: "Seminar"),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: caseStudyController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: "Case Study"),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: miniProjectController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: "Mini Project"),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: attdController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: "Attendance %"),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
                ElevatedButton(
                  onPressed: () async {
                    if (subjectController.text.trim().isEmpty) {
                      messenger.showSnackBar(const SnackBar(content: Text("Please enter subject name")));
                      return;
                    }

                    try {
                      final entry = AcademicPerformance(
                        subjectName: subjectController.text.trim(),
                        facultyName: facultyController.text.trim(),
                        ut1: int.tryParse(ut1Controller.text) ?? 0,
                        ut2: int.tryParse(ut2Controller.text) ?? 0,
                        ut3: int.tryParse(ut3Controller.text) ?? 0,
                        ut4: int.tryParse(ut4Controller.text) ?? 0,
                        ut5: int.tryParse(ut5Controller.text) ?? 0,
                        seminar: int.tryParse(seminarController.text) ?? 0,
                        caseStudy: int.tryParse(caseStudyController.text) ?? 0,
                        miniProject: int.tryParse(miniProjectController.text) ?? 0,
                        attendancePercentage: double.tryParse(attdController.text) ?? 0.0,
                      );

                      final collection = _firestore
                          .collection("students")
                          .doc(widget.studentId)
                          .collection("semesters")
                          .doc(dialogSemester)
                          .collection("academicPerformance");

                      if (existingEntry == null) {
                        await collection.add(entry.toMap());
                      } else {
                        await collection.doc(existingEntry.id).update(entry.toMap());
                      }

                      // Update primary view if we added to a different semester
                      if (existingEntry == null && dialogSemester != _selectedSemester) {
                        setState(() => _selectedSemester = dialogSemester);
                      }

                      // Logging
                      final studentDoc = await _firestore.collection("students").doc(widget.studentId).get();
                      final studentName = studentDoc.data()?["name"] ?? "Unknown Student";
                      await LogAuditService.logAudit(
                        action: existingEntry == null ? "Added Academic Performance" : "Updated Academic Performance",
                        targetName: "$studentName - ${entry.subjectName} ($dialogSemester)",
                      );

                      messenger.showSnackBar(const SnackBar(content: Text("Record saved successfully!")));
                      if (context.mounted) Navigator.pop(context);
                    } catch (e) {
                      print("❌ Error saving academic record: $e");
                      messenger.showSnackBar(
                        SnackBar(
                          backgroundColor: Colors.redAccent,
                          content: Text("Failed to save: Check your database permissions or internet."),
                          action: SnackBarAction(label: "Details", textColor: Colors.white, onPressed: () {
                            showDialog(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text("Error Details"),
                                content: Text(e.toString()),
                                actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("OK"))],
                              ),
                            );
                          }),
                        ),
                      );
                    }
                  },
                  child: const Text("Save"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFDF5),
      appBar: AppBar(
        title: Text("Academics", style: GoogleFonts.outfit(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 20)),
        backgroundColor: const Color(0xFFFFEB3B),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showEntryDialog(),
        backgroundColor: const Color(0xFFF9A825),
        icon: const Icon(Icons.add_rounded, color: Colors.black87),
        label: Text("Add Subject", style: GoogleFonts.outfit(color: Colors.black87, fontWeight: FontWeight.w600)),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF8E1), Color(0xFFFFFDF5)],
            stops: [0.0, 0.3],
          ),
        ),
        child: Column(
          children: [
            // Premium Semester Selector
            Container(
              margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(color: Colors.amber.withOpacity(0.12), blurRadius: 16, offset: const Offset(0, 4), spreadRadius: 2),
                ],
                border: Border.all(color: const Color(0xFFFFEB3B).withOpacity(0.3)),
              ),
              child: DropdownButtonFormField<String>(
                value: _selectedSemester,
                decoration: InputDecoration(
                  labelText: "Select Semester",
                  labelStyle: GoogleFonts.outfit(color: Colors.grey.shade600),
                  prefixIcon: Icon(Icons.calendar_month_rounded, color: Colors.amber.shade700),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFF9A825), width: 2)),
                  filled: true,
                  fillColor: const Color(0xFFFFFDF5),
                ),
                style: GoogleFonts.outfit(color: Colors.black87, fontSize: 14),
                items: _semesters.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                onChanged: (val) {
                  setState(() => _selectedSemester = val!);
                },
              ),
            ),
            
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _firestore
                    .collection("students")
                    .doc(widget.studentId)
                    .collection("semesters")
                    .doc(_selectedSemester)
                    .collection("academicPerformance")
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return ListView.builder(
                      itemCount: 5,
                      itemBuilder: (_, __) => const SkeletonListTile(),
                    );
                  }
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF8E1),
                              shape: BoxShape.circle,
                              boxShadow: [BoxShadow(color: Colors.amber.withOpacity(0.15), blurRadius: 20, spreadRadius: 4)],
                            ),
                            child: Icon(Icons.school_outlined, size: 48, color: Colors.amber.shade600),
                          ),
                          const SizedBox(height: 20),
                          Text("No academic records", style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.grey.shade700)),
                          const SizedBox(height: 6),
                          Text("for $_selectedSemester", style: GoogleFonts.outfit(fontSize: 14, color: Colors.grey.shade500)),
                        ],
                      ),
                    );
                  }

                  final entries = snapshot.data!.docs.map((doc) {
                    return AcademicPerformance.fromMap(doc.data() as Map<String, dynamic>, doc.id);
                  }).toList();

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                    itemCount: entries.length,
                    itemBuilder: (context, index) {
                      final entry = entries[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 12, offset: const Offset(0, 4), spreadRadius: 1),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            decoration: const BoxDecoration(
                              border: Border(left: BorderSide(color: Color(0xFFF9A825), width: 4)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ListTile(
                                  leading: Container(
                                    width: 40, height: 40,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFF8E1),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text("${index + 1}", style: GoogleFonts.outfit(color: Colors.amber.shade900, fontWeight: FontWeight.bold, fontSize: 16)),
                                  ),
                                  title: Text(entry.subjectName, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16)),
                                  subtitle: Text("Faculty: ${entry.facultyName}", style: GoogleFonts.outfit(color: Colors.grey.shade600, fontSize: 13)),
                                  trailing: isFacultyOrAdmin
                                      ? Container(
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFFFF8E1),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: IconButton(
                                            icon: Icon(Icons.edit_rounded, color: Colors.amber.shade800, size: 18),
                                            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                                            padding: EdgeInsets.zero,
                                            onPressed: () => _showEntryDialog(entry),
                                          ),
                                        )
                                      : Icon(Icons.lock_outline, color: Colors.grey.shade400, size: 18),
                                ),
                                Divider(color: Colors.grey.shade200, height: 1),
                                Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    children: [
                                      _buildDataRow("Internal Marks", "UT1: ${entry.ut1} | UT2: ${entry.ut2} | UT3: ${entry.ut3} | UT4: ${entry.ut4} | UT5: ${entry.ut5}"),
                                      const SizedBox(height: 10),
                                      _buildDataRow("Assessments", "Seminar: ${entry.seminar} | Case Study: ${entry.caseStudy} | Project: ${entry.miniProject}"),
                                      const SizedBox(height: 10),
                                      _buildDataRow("Final Attendance", "${entry.attendancePercentage}%", isHighlighted: true),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataRow(String label, String value, {bool isHighlighted = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade600,
              fontSize: 13,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.outfit(
              fontWeight: isHighlighted ? FontWeight.bold : FontWeight.normal,
              color: isHighlighted ? Colors.amber[800] : Colors.black87,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }
}
