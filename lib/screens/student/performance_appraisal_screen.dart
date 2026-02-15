import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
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
      backgroundColor: const Color(0xFFFFFDF5),
      appBar: AppBar(
        title: Text("Performance Appraisal", style: GoogleFonts.outfit(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 20)),
        backgroundColor: const Color(0xFFFFEB3B),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showEntryDialog(),
        backgroundColor: const Color(0xFFF9A825),
        icon: const Icon(Icons.add_rounded, color: Colors.black87),
        label: Text("Add Entry", style: GoogleFonts.outfit(color: Colors.black87, fontWeight: FontWeight.w600)),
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
            // Premium Filter Section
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
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    value: _selectedSemester,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: "Semester",
                      labelStyle: GoogleFonts.outfit(color: Colors.grey.shade600),
                      prefixIcon: Icon(Icons.calendar_today_rounded, size: 20, color: Colors.amber.shade700),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFF9A825), width: 2)),
                      filled: true,
                      fillColor: const Color(0xFFFFFDF5),
                    ),
                    style: GoogleFonts.outfit(color: Colors.black87, fontSize: 14),
                    items: _semesters.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                    onChanged: (val) => setState(() => _selectedSemester = val!),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _selectedCategory,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: "Category",
                      labelStyle: GoogleFonts.outfit(color: Colors.grey.shade600),
                      prefixIcon: Icon(Icons.category_rounded, size: 20, color: Colors.amber.shade700),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFF9A825), width: 2)),
                      filled: true,
                      fillColor: const Color(0xFFFFFDF5),
                    ),
                    style: GoogleFonts.outfit(color: Colors.black87, fontSize: 14),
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
                    return const Center(child: CircularProgressIndicator(color: Color(0xFFF9A825)));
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
                            child: Icon(Icons.assessment_outlined, size: 48, color: Colors.amber.shade600),
                          ),
                          const SizedBox(height: 20),
                          Text("No records found", style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.grey.shade700)),
                          const SizedBox(height: 6),
                          Text("for this category in $_selectedSemester", style: GoogleFonts.outfit(fontSize: 14, color: Colors.grey.shade500)),
                        ],
                      ),
                    );
                  }

                  final entries = snapshot.data!.docs
                      .map((doc) => PerformanceAppraisalEntry.fromMap(doc.id, doc.data() as Map<String, dynamic>))
                      .toList();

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
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          entry.details,
                                          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.amber.shade900),
                                        ),
                                      ),
                                      Container(
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFFF8E1),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: IconButton(
                                          icon: Icon(Icons.edit_rounded, size: 18, color: Colors.amber.shade800),
                                          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                                          padding: EdgeInsets.zero,
                                          onPressed: () => _showEntryDialog(existingEntry: entry),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Divider(color: Colors.grey.shade200, height: 1),
                                  const SizedBox(height: 10),
                                  Text(entry.description, style: GoogleFonts.outfit(fontSize: 14, color: Colors.grey.shade700, height: 1.4)),
                                  if (entry.documentLink != null && entry.documentLink!.isNotEmpty) ...[
                                    const SizedBox(height: 12),
                                    InkWell(
                                      onTap: () => _launchURL(entry.documentLink!),
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                        decoration: BoxDecoration(
                                          color: Colors.blue.shade50,
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.link_rounded, size: 16, color: Colors.blue.shade700),
                                            const SizedBox(width: 6),
                                            Text("View Document", style: GoogleFonts.outfit(color: Colors.blue.shade700, fontWeight: FontWeight.w500, fontSize: 13)),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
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
}
