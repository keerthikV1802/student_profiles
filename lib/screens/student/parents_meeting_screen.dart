import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:new_app/models/parents_meeting_model.dart';

class ParentsMeetingReportScreen extends StatefulWidget {
  const ParentsMeetingReportScreen({super.key});

  @override
  State<ParentsMeetingReportScreen> createState() => _ParentsMeetingReportScreenState();
}

class _ParentsMeetingReportScreenState extends State<ParentsMeetingReportScreen> {
  String _selectedSemester = "Semester 1";
  final List<String> _semesters = List.generate(8, (i) => "Semester ${i + 1}");
  late final String _uid;

  @override
  void initState() {
    super.initState();
    _uid = FirebaseAuth.instance.currentUser!.uid;
  }

  void _showEntryDialog({ParentsMeetingReport? existingEntry}) {
    final reasonController = TextEditingController(text: existingEntry?.reason ?? '');
    final discussionController = TextEditingController(text: existingEntry?.discussion ?? '');
    final recommendationController = TextEditingController(text: existingEntry?.recommendation ?? '');
    final signatureController = TextEditingController(text: existingEntry?.signature ?? '');
    DateTime selectedDate = existingEntry?.date ?? DateTime.now();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text(existingEntry == null ? "Add Parent Meeting" : "Edit Parent Meeting"),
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
                    decoration: const InputDecoration(labelText: "Reason"),
                  ),
                  TextField(
                    controller: discussionController,
                    decoration: const InputDecoration(labelText: "Discussion"),
                    maxLines: 2,
                  ),
                  TextField(
                    controller: recommendationController,
                    decoration: const InputDecoration(labelText: "Recommendation"),
                    maxLines: 2,
                  ),
                  TextField(
                    controller: signatureController,
                    decoration: const InputDecoration(labelText: "Parents Signature / Note"),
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
                      .collection('parents_meetings');

                  final data = {
                    'date': Timestamp.fromDate(selectedDate),
                    'reason': reasonController.text.trim(),
                    'discussion': discussionController.text.trim(),
                    'recommendation': recommendationController.text.trim(),
                    'signature': signatureController.text.trim(),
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
        title: const Text("Parents Meeting Report"),
        backgroundColor: Colors.blueGrey,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showEntryDialog(),
        backgroundColor: Colors.blueGrey,
        child: const Icon(Icons.add, color: Colors.white),
      ),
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
                fillColor: Colors.blueGrey[50],
              ),
              items: _semesters.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
              onChanged: (val) => setState(() => _selectedSemester = val!),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('students')
                  .doc(_uid)
                  .collection('semesters')
                  .doc(_selectedSemester)
                  .collection('parents_meetings')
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
                    .map((doc) => ParentsMeetingReport.fromMap(doc.id, doc.data() as Map<String, dynamic>))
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
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blueGrey),
                                ),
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
                            Text("Discussion:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[700])),
                            Text(report.discussion),
                            const SizedBox(height: 8),
                            Text("Recommendation:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[700])),
                            Text(report.recommendation),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Text("Parents Signature/Note: ", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[700])),
                                Expanded(child: Text(report.signature, style: const TextStyle(fontStyle: FontStyle.italic))),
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
