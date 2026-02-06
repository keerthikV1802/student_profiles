import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:new_app/models/counseling_report_model.dart';

class CounsellingReportScreen extends StatefulWidget {
  final String? studentId;
  const CounsellingReportScreen({super.key, this.studentId});

  @override
  State<CounsellingReportScreen> createState() => _CounsellingReportScreenState();
}

class _CounsellingReportScreenState extends State<CounsellingReportScreen> {
  String _selectedSemester = "Semester 1";
  final List<String> _semesters = List.generate(8, (i) => "Semester ${i + 1}");
  late final String _uid;
  String _userRole = '';
  String? _userDept;
  bool _canEdit = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _uid = widget.studentId ?? FirebaseAuth.instance.currentUser!.uid;
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    try {
      final currentUserId = FirebaseAuth.instance.currentUser!.uid;
      
      // Check user role from users collection
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(currentUserId).get();
      
      if (userDoc.exists) {
        final userData = userDoc.data();
        _userRole = userData?['role'] ?? 'student';
        
        // Get department for faculty/hod
        if (_userRole == 'faculty') {
          final facultyDoc = await FirebaseFirestore.instance.collection('faculty').doc(currentUserId).get();
          _userDept = facultyDoc.data()?['department'];
        } else if (_userRole == 'admin') {
          final hodDoc = await FirebaseFirestore.instance.collection('hod').doc(currentUserId).get();
          _userDept = hodDoc.data()?['department'];
        }
        
        // Get student's department to check access
        final studentDoc = await FirebaseFirestore.instance.collection('students').doc(_uid).get();
        final studentDept = studentDoc.data()?['department'];
        
        // Determine if user can edit (case-insensitive department comparison)
        final userDeptLower = _userDept?.toLowerCase() ?? '';
        final studentDeptLower = studentDept?.toString().toLowerCase() ?? '';
        
        if (_userRole == 'principal') {
          _canEdit = true; // Principal can edit all
        } else if (_userRole == 'admin' && userDeptLower == studentDeptLower) {
          _canEdit = true; // HOD can edit their department
        } else if (_userRole == 'faculty' && userDeptLower == studentDeptLower) {
          _canEdit = true; // Faculty can edit their department
        } else if (_userRole == 'student' && currentUserId == _uid) {
          _canEdit = false; // Students can only view
        } else {
          _canEdit = false; // Default: no edit access
        }
      }
      
      if (mounted) {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      print('Error checking permissions: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _canEdit = false;
        });
      }
    }
  }

  void _showEntryDialog({CounsellingReport? existingEntry}) {
    final reasonController = TextEditingController(text: existingEntry?.reason ?? '');
    final adviceController = TextEditingController(text: existingEntry?.advice ?? '');
    String status = existingEntry?.status ?? 'Improving';
    DateTime selectedDate = existingEntry?.date ?? DateTime.now();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text(existingEntry == null ? "Add Counselling Record" : "Edit Counselling Record"),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    title: Text("Date: ${DateFormat('dd/MM/yyyy').format(selectedDate)}"),
                    trailing: const Icon(Icons.calendar_today),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) {
                        setDialogState(() => selectedDate = picked);
                      }
                    },
                  ),
                  TextField(
                    controller: reasonController,
                    decoration: const InputDecoration(labelText: "Counselling Reason"),
                    maxLines: 2,
                  ),
                  TextField(
                    controller: adviceController,
                    decoration: const InputDecoration(labelText: "Counsellor's Advice"),
                    maxLines: 2,
                  ),
                  DropdownButtonFormField<String>(
                    value: status,
                    items: ["Not Satisfactory", "Improving", "Improved"]
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (val) => setDialogState(() => status = val!),
                    decoration: const InputDecoration(labelText: "Status"),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
              ElevatedButton(
                onPressed: () async {
                  final reportRef = FirebaseFirestore.instance
                      .collection('students')
                      .doc(_uid)
                      .collection('semesters')
                      .doc(_selectedSemester)
                      .collection('counselling_reports');

                  final data = {
                    'date': Timestamp.fromDate(selectedDate),
                    'reason': reasonController.text.trim(),
                    'advice': adviceController.text.trim(),
                    'status': status,
                    'studentId': _uid,
                    'timestamp': FieldValue.serverTimestamp(),
                  };

                  try {
                    if (existingEntry == null) {
                      await reportRef.add(data);
                    } else {
                      await reportRef.doc(existingEntry.id).update(data);
                    }
                    if (mounted) Navigator.pop(context);
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
                      );
                    }
                  }
                },
                child: const Text("Save"),
              ),
            ],
          );
        }
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Counselling Report"),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: _canEdit
          ? FloatingActionButton(
              onPressed: () => _showEntryDialog(),
              backgroundColor: Colors.teal,
              child: const Icon(Icons.add, color: Colors.white),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: DropdownButtonFormField<String>(
              value: _selectedSemester,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: "Select Semester",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: Colors.teal[50],
              ),
              items: _semesters.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
              onChanged: (val) => setState(() => _selectedSemester = val!),
            ),
          ),
          if (_isLoading)
            const Expanded(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (!_canEdit)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue.shade700),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "You can only view counseling records. Contact faculty to add entries.",
                        style: TextStyle(color: Colors.blue.shade900),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (!_isLoading)
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('students')
                  .doc(_uid)
                  .collection('semesters')
                  .doc(_selectedSemester)
                  .collection('counselling_reports')
                  .orderBy('date', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text("No records found"));
                }

                final reports = snapshot.data!.docs
                    .map((doc) => CounsellingReport.fromMap(doc.id, doc.data() as Map<String, dynamic>))
                    .toList();

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: reports.length,
                  itemBuilder: (context, index) {
                    final report = reports[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  DateFormat('dd MMM yyyy').format(report.date),
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.teal),
                                ),
                                if (_canEdit)
                                  IconButton(
                                    icon: const Icon(Icons.edit, size: 20),
                                    onPressed: () => _showEntryDialog(existingEntry: report),
                                  ),
                              ],
                            ),
                            const Divider(),
                            Text("Reason:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[700])),
                            Text(report.reason),
                            const SizedBox(height: 8),
                            Text("Advice:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[700])),
                            Text(report.advice),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Text("Status: ", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[700])),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: (report.status == "Improved" ? Colors.green : (report.status == "Improving" ? Colors.orange : Colors.red)).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(color: report.status == "Improved" ? Colors.green : (report.status == "Improving" ? Colors.orange : Colors.red)),
                                  ),
                                  child: Text(
                                    report.status,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: report.status == "Improved" ? Colors.green : (report.status == "Improving" ? Colors.orange : Colors.red),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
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
    );
  }
}
