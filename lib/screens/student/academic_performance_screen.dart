import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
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
      appBar: AppBar(
        title: const Text("Academics"),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showEntryDialog(),
        backgroundColor: Colors.teal,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          // Semester Selector at top of body
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: DropdownButtonFormField<String>(
              value: _selectedSemester,
              decoration: InputDecoration(
                labelText: "Select Semester",
                prefixIcon: const Icon(Icons.calendar_month),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: Colors.grey[100],
              ),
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
                        Icon(Icons.assignment_late_outlined, size: 60, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        Text(
                          "No academic records for $_selectedSemester.",
                          style: TextStyle(color: Colors.grey[600], fontSize: 16),
                        ),
                      ],
                    ),
                  );
                }

                final entries = snapshot.data!.docs.map((doc) {
                  return AcademicPerformance.fromMap(doc.data() as Map<String, dynamic>, doc.id);
                }).toList();

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 80), // Pad for FAB
                  itemCount: entries.length,
                  itemBuilder: (context, index) {
                    final entry = entries[index];
                    return Card(
                      elevation: 2,
                      margin: const EdgeInsets.only(bottom: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.teal[50],
                              child: Text("${index + 1}", style: TextStyle(color: Colors.teal[700], fontWeight: FontWeight.bold)),
                            ),
                            title: Text(entry.subjectName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
                            subtitle: Text("Faculty: ${entry.facultyName}"),
                            trailing: isFacultyOrAdmin
                                ? IconButton(
                                    icon: const Icon(Icons.edit, color: Colors.blue),
                                    onPressed: () => _showEntryDialog(entry),
                                  )
                                : const Icon(Icons.lock_outline, color: Colors.grey, size: 20),
                          ),
                          const Divider(height: 1),
                          Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              children: [
                                _buildDataRow("Internal Marks", "UT1: ${entry.ut1} | UT2: ${entry.ut2} | UT3: ${entry.ut3} | UT4: ${entry.ut4} | UT5: ${entry.ut5}"),
                                const SizedBox(height: 8),
                                _buildDataRow("Assessments", "Seminar: ${entry.seminar} | Case Study: ${entry.caseStudy} | Project: ${entry.miniProject}"),
                                const SizedBox(height: 8),
                                _buildDataRow("Final Attendance", "${entry.attendancePercentage}%", isHighlighted: true),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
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
            style: TextStyle(
              fontWeight: FontWeight.w500,
              color: Colors.grey[600],
              fontSize: 13,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontWeight: isHighlighted ? FontWeight.bold : FontWeight.normal,
              color: isHighlighted ? Colors.teal[700] : Colors.black87,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }
}
