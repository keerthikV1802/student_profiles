import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:new_app/models/performance_appraisal_model.dart';
import 'package:url_launcher/url_launcher.dart';

class PerformanceAppraisalScreen extends StatefulWidget {
  const PerformanceAppraisalScreen({super.key});

  @override
  State<PerformanceAppraisalScreen> createState() => _PerformanceAppraisalScreenState();
}

class _PerformanceAppraisalScreenState extends State<PerformanceAppraisalScreen> {
  String _selectedSemester = "Semester 1";
  String _selectedCategory = "GPA / CGPA";
  final List<String> _semesters = List.generate(8, (i) => "Semester ${i + 1}");

  final List<String> _categories = [
    "GPA / CGPA",
    "Mini-Project Completed",
    "Seminar Presentation",
    "Case-study Presentation",
    "Industrial visit",
    "In-plant training",
    "Internship (without stipend)",
    "Internship (with stipend)",
    "Professional Membership",
    "FAC Participation",
    "Project Contest Participation",
    "Project Fund Received",
    "Design contest Participation",
    "Ideathon/Hackathon Participation",
    "Paper Presentation in Symposium",
    "Paper Presentation in Conference",
    "Published paper in Journal",
    "Certification courses completed",
    "Foreign Language Certificate",
    "NSS activity Participation",
    "YRC activity participation",
    "Sports participation",
    "Games participation",
    "Placement training undertaken",
    "Entrepreneur training undertaken",
    "Higher Studies training undertaken",
    "UPSC Exam training undertaken",
    "GATE Exam training undertaken",
    "TOEFL / IELTS preparation",
    "GRE / GMAT / CAT preparation",
    "Other",
  ];

  late final String _uid;

  @override
  void initState() {
    super.initState();
    _uid = FirebaseAuth.instance.currentUser!.uid;
  }

  void _showEntryDialog({PerformanceAppraisalEntry? existingEntry}) {
    final detailsController = TextEditingController(text: existingEntry?.details ?? '');
    final descriptionController = TextEditingController(text: existingEntry?.description ?? '');
    final linkController = TextEditingController(text: existingEntry?.documentLink ?? '');
    String dialogCategory = existingEntry?.category ?? _selectedCategory;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text(existingEntry == null ? "Add Entry" : "Edit Entry"),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    value: dialogCategory,
                    isExpanded: true,
                    items: _categories.map((c) => DropdownMenuItem(
                      value: c, 
                      child: Text(c, overflow: TextOverflow.ellipsis),
                    )).toList(),
                    onChanged: (val) => setDialogState(() => dialogCategory = val!),
                    decoration: const InputDecoration(labelText: "Category"),
                  ),
                  TextField(
                    controller: detailsController,
                    decoration: const InputDecoration(labelText: "Details (e.g. Title, Rank)"),
                  ),
                  TextField(
                    controller: descriptionController,
                    decoration: const InputDecoration(labelText: "Description"),
                    maxLines: 3,
                  ),
                  TextField(
                    controller: linkController,
                    decoration: const InputDecoration(labelText: "Document Link (Optional)"),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
              ElevatedButton(
                onPressed: () async {
                  final appraisalRef = FirebaseFirestore.instance
                      .collection('students')
                      .doc(_uid)
                      .collection('semesters')
                      .doc(_selectedSemester)
                      .collection('appraisal');
                  
                  final data = {
                    'category': dialogCategory,
                    'details': detailsController.text.trim(),
                    'description': descriptionController.text.trim(),
                    'documentLink': linkController.text.trim(),
                    // No longer strictly need semester field in doc, but keeping it for flexibility/queries
                    'semester': _selectedSemester,
                    'timestamp': FieldValue.serverTimestamp(),
                    'studentId': _uid,
                  };

                  try {
                    if (existingEntry == null) {
                      await appraisalRef.add(data);
                    } else {
                      await appraisalRef.doc(existingEntry.id).update(data);
                    }

                    if (mounted) Navigator.pop(context);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Saved successfully")),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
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

  Future<void> _launchURL(String url) async {
    final uri = Uri.parse(url);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Performance Appraisal"),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showEntryDialog(),
        backgroundColor: Colors.indigo,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          // Filter Section
          Container(
            padding: const EdgeInsets.all(16.0),
            color: Colors.indigo[50],
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  value: _selectedSemester,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: "Selected Semester",
                    prefixIcon: const Icon(Icons.calendar_today, size: 20),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  items: _semesters.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                  onChanged: (val) => setState(() => _selectedSemester = val!),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _selectedCategory,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: "Selected Category",
                    prefixIcon: const Icon(Icons.category, size: 20),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  items: _categories.map((c) => DropdownMenuItem(
                    value: c,
                    child: Text(c, overflow: TextOverflow.ellipsis),
                  )).toList(),
                  onChanged: (val) => setState(() => _selectedCategory = val!),
                ),
              ],
            ),
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('students')
                  .doc(_uid)
                  .collection('semesters')
                  .doc(_selectedSemester)
                  .collection('appraisal')
                  .where('category', isEqualTo: _selectedCategory)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.info_outline, size: 64, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        Text(
                          "No records found for this category\nin $_selectedSemester",
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  );
                }

                final entries = snapshot.data!.docs
                    .map((doc) => PerformanceAppraisalEntry.fromMap(doc.id, doc.data() as Map<String, dynamic>))
                    .toList();

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: entries.length,
                  itemBuilder: (context, index) {
                    final entry = entries[index];

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 2,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    entry.details,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.indigo),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.edit, size: 20, color: Colors.blue),
                                  onPressed: () => _showEntryDialog(existingEntry: entry),
                                ),
                              ],
                            ),
                            const Divider(),
                            Text(entry.description, style: const TextStyle(fontSize: 14)),
                            if (entry.documentLink != null && entry.documentLink!.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              InkWell(
                                onTap: () => _launchURL(entry.documentLink!),
                                child: Row(
                                  children: [
                                    const Icon(Icons.link, size: 16, color: Colors.blue),
                                    const SizedBox(width: 4),
                                    const Text("View Document", style: TextStyle(color: Colors.blue, decoration: TextDecoration.underline)),
                                  ],
                                ),
                              ),
                            ],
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
