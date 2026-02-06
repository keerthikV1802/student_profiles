import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:new_app/services/log_audit.dart';
import '../../widgets/skeleton_loader.dart';

class SemesterScreen extends StatefulWidget {
  final String semesterName;
  final String? studentId;

  const SemesterScreen({
    super.key,
    required this.semesterName,
    this.studentId,
  });

  @override
  State<SemesterScreen> createState() => _SemesterScreenState();
}

class _SemesterScreenState extends State<SemesterScreen> {
  late final String targetUid;
  double calculatedGPA = 0.0;
  double calculatedCGPA = 0.0;
  bool isFacultyOrAdmin = false;
  late String _selectedSemester;
  final List<String> _semesters = List.generate(8, (i) => "Semester ${i + 1}");

  @override
  void initState() {
    super.initState();
    final currentUid = FirebaseAuth.instance.currentUser!.uid;
    targetUid = widget.studentId ?? currentUid;
    _selectedSemester = widget.semesterName;
    _checkRole();
    _refreshData();
  }

  Future<void> _refreshData() async {
    await _recalculateGPA();
    await _recalculateCGPA();
  }

  Future<void> _checkRole() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final userDoc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
    if (userDoc.exists) {
      final role = userDoc['role'];
      if (role == 'faculty' || role == 'admin') {
        setState(() => isFacultyOrAdmin = true);
      }
    }
  }

  /// 🔹 Recalculate GPA for selected semester
  Future<void> _recalculateGPA() async {
    final snapshot = await FirebaseFirestore.instance
        .collection("students")
        .doc(targetUid)
        .collection("semesters")
        .doc(_selectedSemester)
        .collection("semesterMarks")
        .get();

    if (snapshot.docs.isEmpty) {
      if (mounted) setState(() => calculatedGPA = 0.0);
      return;
    }

    double totalPoints = 0;
    int totalCredits = 0;

    for (var doc in snapshot.docs) {
      final course = doc.data();
      final grade = course["grade"];
      final credits = int.tryParse(course["credits"].toString()) ?? 0;

      final points = _gradeToPoint(grade) * credits;
      totalPoints += points;
      totalCredits += credits;
    }

    if (mounted) {
      setState(() {
        calculatedGPA = totalCredits > 0 ? totalPoints / totalCredits : 0.0;
      });
    }
  }

  /// 🔹 Recalculate CGPA (Across all semesters)
  Future<void> _recalculateCGPA() async {
    final snapshot = await FirebaseFirestore.instance
        .collectionGroup('semesterMarks')
        .where('studentId', isEqualTo: targetUid)
        .get();

    if (snapshot.docs.isEmpty) {
      if (mounted) setState(() => calculatedCGPA = 0.0);
      return;
    }

    double totalPoints = 0;
    int totalCredits = 0;

    for (var doc in snapshot.docs) {
      final course = doc.data() as Map<String, dynamic>;
      final grade = course["grade"] ?? "";
      final credits = int.tryParse(course["credits"].toString()) ?? 0;

      final gp = _gradeToPoint(grade);
      totalPoints += gp * credits;
      totalCredits += credits;
    }

    if (mounted) {
      setState(() {
        calculatedCGPA = totalCredits > 0 ? totalPoints / totalCredits : 0.0;
      });
    }
  }

  /// 🔹 Convert grade to numeric points
  double _gradeToPoint(String grade) {
    switch (grade.toUpperCase()) {
      case "O": return 10.0;
      case "A+": return 9.0;
      case "A": return 8.0;
      case "B+": return 7.0;
      case "B": return 6.0;
      case "C": return 5.0;
      default: return 0.0;
    }
  }

  void _showAddCourseDialog() {
    final codeController = TextEditingController();
    final titleController = TextEditingController();
    final creditsController = TextEditingController();
    String selectedGrade = "O";
    String selectedAttempt = "1";
    String dialogSemester = _selectedSemester;

    showDialog(
      context: context,
      builder: (context) {
        final messenger = ScaffoldMessenger.of(context);
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text("Add Semester Course"),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      value: dialogSemester,
                      items: _semesters.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                      onChanged: (val) => setDialogState(() => dialogSemester = val!),
                      decoration: const InputDecoration(labelText: "Semester"),
                    ),
                    TextField(controller: codeController, decoration: const InputDecoration(labelText: "Course Code")),
                    TextField(controller: titleController, decoration: const InputDecoration(labelText: "Course Title")),
                    TextField(controller: creditsController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Credits")),
                    DropdownButtonFormField<String>(
                      value: selectedGrade,
                      items: ["O", "A+", "A", "B+", "B", "C", "RA"]
                          .map((grade) => DropdownMenuItem(value: grade, child: Text(grade))).toList(),
                      onChanged: (val) => selectedGrade = val!,
                      decoration: const InputDecoration(labelText: "Grade"),
                    ),
                    DropdownButtonFormField<String>(
                      value: selectedAttempt,
                      items: ["1", "2", "3", "4", "5", "6", "7", "8"].map((att) => DropdownMenuItem(value: att, child: Text("Attempt $att"))).toList(),
                      onChanged: (val) => selectedAttempt = val!,
                      decoration: const InputDecoration(labelText: "Attempt"),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
                ElevatedButton(
                  onPressed: () async {
                    if (codeController.text.isEmpty || titleController.text.isEmpty) {
                      messenger.showSnackBar(const SnackBar(content: Text("Please fill all fields")));
                      return;
                    }

                    try {
                      await FirebaseFirestore.instance
                          .collection("students")
                          .doc(targetUid)
                          .collection("semesters")
                          .doc(dialogSemester)
                          .collection("semesterMarks")
                          .doc(codeController.text.trim())
                          .set({
                        "code": codeController.text.trim(),
                        "title": titleController.text.trim(),
                        "grade": selectedGrade,
                        "attempt": selectedAttempt,
                        "credits": int.tryParse(creditsController.text.trim()) ?? 0,
                        "timestamp": FieldValue.serverTimestamp(),
                        "studentId": targetUid,
                      });

                      if (dialogSemester != _selectedSemester) {
                        setState(() => _selectedSemester = dialogSemester);
                      }
                      _refreshData();
                      if (context.mounted) Navigator.pop(context);
                      messenger.showSnackBar(const SnackBar(content: Text("Course added successfully")));
                    } catch (e) {
                      messenger.showSnackBar(SnackBar(content: Text("Error: $e")));
                    }
                  },
                  child: const Text("Save"),
                ),
              ],
            );
          }
        );
      },
    );
  }

  void _showEditCourseDialog(String docId, Map<String, dynamic> data) {
    final codeController = TextEditingController(text: data["code"]);
    final titleController = TextEditingController(text: data["title"]);
    final creditsController = TextEditingController(text: "${data["credits"]}");
    String selectedGrade = data["grade"] ?? "O";
    String selectedAttempt = data["attempt"] ?? "1";

    showDialog(
      context: context,
      builder: (context) {
        final messenger = ScaffoldMessenger.of(context);
        return AlertDialog(
          title: const Text("Edit Course"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: codeController, decoration: const InputDecoration(labelText: "Course Code"), enabled: false),
                TextField(controller: titleController, decoration: const InputDecoration(labelText: "Course Title")),
                TextField(controller: creditsController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Credits")),
                DropdownButtonFormField<String>(
                  value: selectedGrade,
                  items: ["O", "A+", "A", "B+", "B", "C", "RA"]
                      .map((grade) => DropdownMenuItem(value: grade, child: Text(grade))).toList(),
                  onChanged: (val) => selectedGrade = val!,
                  decoration: const InputDecoration(labelText: "Grade"),
                ),
                DropdownButtonFormField<String>(
                  value: selectedAttempt,
                  items: ["1", "2", "3", "4", "5", "6", "7", "8"]
                      .map((att) => DropdownMenuItem(value: att, child: Text("Attempt $att")))
                      .toList(),
                  onChanged: (val) => selectedAttempt = val!,
                  decoration: const InputDecoration(labelText: "Attempt"),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            ElevatedButton(
              onPressed: () async {
                try {
                  await FirebaseFirestore.instance
                      .collection("students")
                      .doc(targetUid)
                      .collection("semesters")
                      .doc(_selectedSemester)
                      .collection("semesterMarks")
                      .doc(docId)
                      .update({
                    "title": titleController.text.trim(),
                    "credits": int.tryParse(creditsController.text.trim()) ?? 0,
                    "grade": selectedGrade,
                    "attempt": selectedAttempt,
                  });

                  _refreshData();
                  if (context.mounted) Navigator.pop(context);
                  messenger.showSnackBar(const SnackBar(content: Text("Updated successfully")));
                } catch (e) {
                  messenger.showSnackBar(SnackBar(content: Text("Error: $e")));
                }
              },
              child: const Text("Save"),
            ),
          ],
        );
      }
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Semester Marks")),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddCourseDialog,
        backgroundColor: Colors.orange,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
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
                _recalculateGPA();
              },
            ),
          ),

          // GPA & CGPA Display
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.orange[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange[200]!),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("Semester GPA:", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    Text(calculatedGPA.toStringAsFixed(2), 
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.orange)),
                  ],
                ),
                const Divider(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("Overall CGPA:", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    Text(calculatedCGPA.toStringAsFixed(2), 
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.orange[800])),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text("Saved Courses:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ),
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection("students")
                  .doc(targetUid)
                  .collection("semesters")
                  .doc(_selectedSemester)
                  .collection("semesterMarks")
                  .orderBy("timestamp", descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return ListView.builder(
                    itemCount: 5,
                    itemBuilder: (_, __) => const SkeletonListTile(),
                  );
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text("No courses added for this semester"));
                }

                final docs = snapshot.data!.docs;
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.orange[50],
                          child: Text(data["grade"] ?? "?", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.orange)),
                        ),
                        title: Text("${data["code"]} - ${data["title"]}"),
                        subtitle: Text("Credits: ${data["credits"]} | Attempt: ${data["attempt"]}"),
                        trailing: isFacultyOrAdmin
                            ? IconButton(
                                icon: const Icon(Icons.edit, color: Colors.blue),
                                onPressed: () => _showEditCourseDialog(docs[index].id, data),
                              )
                            : null,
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
}
