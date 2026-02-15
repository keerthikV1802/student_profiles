import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:new_app/screens/student_home.dart';

class CoCurricularScreen extends StatefulWidget {
  final String? studentId; // ✅ NEW optional param

  const CoCurricularScreen({super.key, this.studentId});

  @override
  State<CoCurricularScreen> createState() => _CoCurricularScreenState();
}

class _CoCurricularScreenState extends State<CoCurricularScreen> {
  final _firestore = FirebaseFirestore.instance;
  
  late final String targetUid; // ✅ Will hold studentId or own uid

  // controllers
  final _seminarController = TextEditingController();
  final _paperController = TextEditingController();
  final _quizController = TextEditingController();
  final _projectController = TextEditingController();
  final _visitController = TextEditingController();
  final _trainingController = TextEditingController();
  final _softwareController = TextEditingController();
  final _sympoController = TextEditingController();
  final _otherController = TextEditingController();
 
  // Professional Details Controllers
  final _objectiveController = TextEditingController();
  final _linkedinController = TextEditingController();
  final _githubController = TextEditingController();
  final _portfolioController = TextEditingController();
  final _technicalSkillsController = TextEditingController();
  final _softSkillsController = TextEditingController();
  final _languagesController = TextEditingController();
 
  // Internship Controllers
  final _internCompanyController = TextEditingController();
  final _internRoleController = TextEditingController();
  final _internDurationController = TextEditingController();

  // Project Controllers
  final _projTitleController = TextEditingController();
  final _projDescController = TextEditingController();
 
  final _degreeController = TextEditingController();
  final _institutionController = TextEditingController();
  final _yearController = TextEditingController();
  final _cgpaController = TextEditingController();

  final _certTitleController = TextEditingController();
  final _certLinkController = TextEditingController();

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final currentUid = FirebaseAuth.instance.currentUser!.uid;
    targetUid = widget.studentId ?? currentUid; // ✅ fallback to self
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    if (!mounted) return;
    try {
      final doc = await _docRef.get();
      if (doc.exists && mounted) {
        final data = doc.data()!;
        final prof = data['professional'] as Map<String, dynamic>? ?? {};
        final edu = data['education'] as Map<String, dynamic>? ?? {};
        final intern = data['internship'] as Map<String, dynamic>? ?? {};
        
        setState(() {
          _objectiveController.text = prof['objective']?.toString() ?? '';
          _linkedinController.text = prof['linkedin']?.toString() ?? '';
          _githubController.text = prof['github']?.toString() ?? '';
          _portfolioController.text = prof['portfolio']?.toString() ?? '';
          
          _internCompanyController.text = intern['company']?.toString() ?? '';
          _internRoleController.text = intern['role']?.toString() ?? '';
          _internDurationController.text = intern['duration']?.toString() ?? '';
          
          _degreeController.text = edu['degree']?.toString() ?? '';
          _institutionController.text = edu['institution']?.toString() ?? '';
          _yearController.text = edu['yearOfPassing']?.toString() ?? '';
          _cgpaController.text = edu['cgpa']?.toString() ?? '';
        });
      }
    } catch (e) {
      debugPrint("Error loading initial data: $e");
    }
  }

  Future<void> _syncFromProfile() async {
    setState(() => _isSaving = true);
    try {
      final studentDoc = await _firestore.collection('students').doc(targetUid).get();
      if (studentDoc.exists && mounted) {
        final s = studentDoc.data()!;
        setState(() {
          _degreeController.text = "B.E. ${s['department'] ?? ''}";
          _institutionController.text = "Your College Name"; // Adjust if needed
          _yearController.text = (s['admissionYear'] != null) ? (s['admissionYear'] + 4).toString() : "";
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile details synced! Review and save.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Sync failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _suggestSkills() async {
    setState(() => _isSaving = true);
    try {
      final sems = List.generate(8, (i) => "Semester ${i + 1}");
      Set<String> subjects = {};
      
      for (var sem in sems) {
        final snap = await _firestore
            .collection('students')
            .doc(targetUid)
            .collection('semesters')
            .doc(sem)
            .collection('academicPerformance')
            .get();
        for (var doc in snap.docs) {
          final sub = doc.data()['subjectName'] as String?;
          if (sub != null && sub.isNotEmpty) subjects.add(sub);
        }
      }

      if (subjects.isNotEmpty && mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("Suggested Skills"),
            content: SingleChildScrollView(
              child: Wrap(
                spacing: 8,
                children: subjects.map((s) => ActionChip(
                  label: Text(s),
                  onPressed: () {
                    _technicalSkillsController.text = s;
                    Navigator.pop(context);
                  },
                )).toList(),
              ),
            ),
            actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("Close"))],
          ),
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No academic subjects found to suggest skills.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to fetch subjects: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }


  DocumentReference<Map<String, dynamic>> get _docRef {
    return _firestore
        .collection('students')
        .doc(targetUid) // ✅ use targetUid
        .collection('coCurricular')
        .doc('details');
  }

  // Add list item
  Future<void> _addListItem(
    String field,
    String value, {
    required TextEditingController controller,
  }) async {
    if (value.trim().isEmpty) return;

    setState(() => _isSaving = true);
    try {
      await _docRef.set(
        {field: FieldValue.arrayUnion([value])},
        SetOptions(merge: true),
      );
      controller.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  // Remove list item
  Future<void> _removeListItem(String field, dynamic value) async {
    try {
      await _docRef.set(
        {field: FieldValue.arrayRemove([value])},
        SetOptions(merge: true),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Remove failed: $e')),
        );
      }
    }
  }

  // Save education
  Future<void> _saveEducation() async {
    final degree = _degreeController.text.trim();
    final institution = _institutionController.text.trim();
    final year = int.tryParse(_yearController.text.trim());
    final cgpa = double.tryParse(_cgpaController.text.trim());

    final education = <String, dynamic>{
      if (degree.isNotEmpty) 'degree': degree,
      if (institution.isNotEmpty) 'institution': institution,
      if (year != null) 'yearOfPassing': year,
      if (cgpa != null) 'cgpa': cgpa,
    };

    setState(() => _isSaving = true);
    try {
      await _docRef.set({'education': education}, SetOptions(merge: true));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Education saved')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Save failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  // Save Professional Details
  Future<void> _saveProfessionalDetails() async {
    final objective = _objectiveController.text.trim();
    final linkedin = _linkedinController.text.trim();
    final github = _githubController.text.trim();
    final portfolio = _portfolioController.text.trim();

    final details = {
      if (objective.isNotEmpty) 'objective': objective,
      if (linkedin.isNotEmpty) 'linkedin': linkedin,
      if (github.isNotEmpty) 'github': github,
      if (portfolio.isNotEmpty) 'portfolio': portfolio,
    };

    setState(() => _isSaving = true);
    try {
      await _docRef.set({'professional': details}, SetOptions(merge: true));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Professional links saved')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Save failed: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  // Save Internship
  Future<void> _saveInternship() async {
    final company = _internCompanyController.text.trim();
    final role = _internRoleController.text.trim();
    final duration = _internDurationController.text.trim();

    final internData = {
      if (company.isNotEmpty) 'company': company,
      if (role.isNotEmpty) 'role': role,
      if (duration.isNotEmpty) 'duration': duration,
    };

    setState(() => _isSaving = true);
    try {
      await _docRef.set({'internship': internData}, SetOptions(merge: true));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Internship details saved')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Save failed: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  // Add structured project
  Future<void> _addStructuredProject() async {
    final title = _projTitleController.text.trim();
    final desc = _projDescController.text.trim();
    if (title.isEmpty) return;

    final projMap = {"title": title, "description": desc};

    setState(() => _isSaving = true);
    try {
      await _docRef.set(
        {"structuredProjects": FieldValue.arrayUnion([projMap])},
        SetOptions(merge: true),
      );
      _projTitleController.clear();
      _projDescController.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _removeStructuredProject(Map<String, dynamic> proj) async {
    try {
      await _docRef.set(
        {"structuredProjects": FieldValue.arrayRemove([proj])},
        SetOptions(merge: true),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Remove failed: $e')),
        );
      }
    }
  }

  // Add certificate
  Future<void> _addCertificate() async {
    final title = _certTitleController.text.trim();
    final url = _certLinkController.text.trim();
    if (title.isEmpty || url.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter title and link')),
        );
      }
      return;
    }

    final certMap = {"title": title, "url": url};

    setState(() => _isSaving = true);
    try {
      await _docRef.set(
        {"certificates": FieldValue.arrayUnion([certMap])},
        SetOptions(merge: true),
      );
      _certTitleController.clear();
      _certLinkController.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _removeCertificate(Map<String, dynamic> cert) async {
    try {
      await _docRef.set(
        {"certificates": FieldValue.arrayRemove([cert])},
        SetOptions(merge: true),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Remove failed: $e')),
        );
      }
    }
  }

  Widget _sectionCard({
  required String title,
  required TextEditingController controller,
  required String fieldKey,
  required Map<String, dynamic> docData,
  Widget? trailing,
}) {
  final List existing = (docData[fieldKey] as List<dynamic>?) ?? [];
  return Container(
    margin: const EdgeInsets.symmetric(vertical: 8),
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
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(title, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.amber.shade900)),
                if (trailing != null) trailing,
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    decoration: InputDecoration(
                      hintText: 'Enter $title',
                      hintStyle: GoogleFonts.outfit(fontSize: 13, color: Colors.grey.shade400),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFF9A825), width: 2)),
                      filled: true,
                      fillColor: const Color(0xFFFFFDF5),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: _isSaving
                      ? null
                      : () => _addListItem(fieldKey, controller.text,
                          controller: controller),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF9A825),
                    foregroundColor: Colors.black87,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text('Add', style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
                )
              ],
            ),
            const SizedBox(height: 12),
            if (existing.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: existing.map<Widget>((e) {
                  return Chip(
                    label: Text(e.toString(), style: GoogleFonts.outfit(fontSize: 13)),
                    deleteIcon: Icon(Icons.close, size: 16, color: Colors.amber.shade800),
                    backgroundColor: const Color(0xFFFFF8E1),
                    side: BorderSide(color: const Color(0xFFFFEB3B).withOpacity(0.3)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    onDeleted: () => _removeListItem(fieldKey, e),
                  );
                }).toList(),
              )
            else
              Text('No items added', style: GoogleFonts.outfit(color: Colors.grey.shade500, fontSize: 13)),
          ],
        ),
      ),
    ),
  );
}
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFDF5),
      appBar: AppBar(
        title: Text("Co-Curricular Activities", style: GoogleFonts.outfit(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 20)),
        backgroundColor: const Color(0xFFFFEB3B),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => StudentHomeScreen(),
                ),
              );
            }
          },
        ),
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
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _docRef.snapshots(),
        builder: (context, snapshot) {
          final docData = snapshot.data?.data() ?? {};
          final certificates = (docData['certificates'] as List<dynamic>?) ?? [];

          return SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                // Essential Details Note
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(color: Colors.amber.withOpacity(0.12), blurRadius: 16, offset: const Offset(0, 4), spreadRadius: 2),
                    ],
                    border: Border.all(color: const Color(0xFFFFEB3B).withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF8E1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(Icons.info_outline_rounded, color: Colors.amber.shade800, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          "Fill in your Professional Summary, Skills, and Social Links below to generate a professional resume!",
                          style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.amber.shade900),
                        ),
                      ),
                    ],
                  ),
                ),

                // Professional Presence Card
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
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
                      padding: const EdgeInsets.all(16),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Professional Presence", style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.amber.shade900)),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _objectiveController,
                          maxLines: 3,
                          decoration: InputDecoration(
                            labelText: "Career Objective / Professional Summary",
                            labelStyle: GoogleFonts.outfit(fontSize: 13),
                            hintText: "Briefly describe your career goals and profile...",
                            hintStyle: GoogleFonts.outfit(fontSize: 13, color: Colors.grey.shade400),
                            alignLabelWithHint: true,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFF9A825), width: 2)),
                            filled: true,
                            fillColor: const Color(0xFFFFFDF5),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(controller: _linkedinController, decoration: InputDecoration(labelText: "LinkedIn URL", labelStyle: GoogleFonts.outfit(fontSize: 13), prefixIcon: const Icon(Icons.link), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)), filled: true, fillColor: const Color(0xFFFFFDF5))),
                        const SizedBox(height: 10),
                        TextField(controller: _githubController, decoration: InputDecoration(labelText: "GitHub URL", labelStyle: GoogleFonts.outfit(fontSize: 13), prefixIcon: const Icon(Icons.terminal), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)), filled: true, fillColor: const Color(0xFFFFFDF5))),
                        const SizedBox(height: 10),
                        TextField(controller: _portfolioController, decoration: InputDecoration(labelText: "Portfolio / Other Links", labelStyle: GoogleFonts.outfit(fontSize: 13), prefixIcon: const Icon(Icons.language), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)), filled: true, fillColor: const Color(0xFFFFFDF5))),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _isSaving ? null : _saveProfessionalDetails,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFF9A825),
                              foregroundColor: Colors.black87,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: Text("Save Links & Summary", style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ),
                ),

                // Education
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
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
                      padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Education", style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.amber.shade900)),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _degreeController,
                          decoration: InputDecoration(labelText: "Degree / Course", labelStyle: GoogleFonts.outfit(fontSize: 13), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)), filled: true, fillColor: const Color(0xFFFFFDF5)),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _institutionController,
                          decoration: InputDecoration(labelText: "Institution / College", labelStyle: GoogleFonts.outfit(fontSize: 13), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)), filled: true, fillColor: const Color(0xFFFFFDF5)),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _yearController,
                                decoration: InputDecoration(labelText: "Year of Passing", labelStyle: GoogleFonts.outfit(fontSize: 13), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)), filled: true, fillColor: const Color(0xFFFFFDF5)),
                                keyboardType: TextInputType.number,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _cgpaController,
                                decoration: InputDecoration(labelText: "CGPA / %", labelStyle: GoogleFonts.outfit(fontSize: 13), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)), filled: true, fillColor: const Color(0xFFFFFDF5)),
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ElevatedButton(
                              onPressed: _isSaving ? null : _saveEducation,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFF9A825),
                                foregroundColor: Colors.black87,
                                elevation: 0,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              child: Text("Save Education", style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
                            ),
                            OutlinedButton.icon(
                              onPressed: _isSaving ? null : _syncFromProfile,
                              icon: const Icon(Icons.sync, size: 18),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Color(0xFFF9A825)),
                                foregroundColor: Colors.amber.shade900,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              label: Text("Sync from Profile", style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
                            ),
                          ],
                        )
                      ],
                    ),
                  ),
                  ),
                ),

                _sectionCard(
                    title: "Technical Skills (e.g., Python, Flutter)",
                    controller: _technicalSkillsController,
                    fieldKey: "technicalSkills",
                    docData: docData,
                    trailing: OutlinedButton.icon(
                      onPressed: _isSaving ? null : _suggestSkills,
                      icon: const Icon(Icons.lightbulb_outline, size: 16),
                      label: const Text("Suggest from Subjects", style: TextStyle(fontSize: 10)),
                    )),
                _sectionCard(
                    title: "Soft Skills (e.g., Leadership, Communication)",
                    controller: _softSkillsController,
                    fieldKey: "softSkills",
                    docData: docData),
                _sectionCard(
                    title: "Languages Known",
                    controller: _languagesController,
                    fieldKey: "languages",
                    docData: docData),

                // Internship Card
                Card(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Internship / Experience", style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        TextField(controller: _internCompanyController, decoration: const InputDecoration(labelText: "Company / Organization Name")),
                        TextField(controller: _internRoleController, decoration: const InputDecoration(labelText: "Role / Position")),
                        TextField(controller: _internDurationController, decoration: const InputDecoration(labelText: "Duration (e.g. 1 Month)")),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: _isSaving ? null : _saveInternship,
                          child: const Text("Save Internship Details"),
                        )
                      ],
                    ),
                  ),
                ),

                // Structured Projects
                Card(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Detailed Projects (with Descriptions)", style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        TextField(controller: _projTitleController, decoration: const InputDecoration(labelText: "Project Title")),
                        TextField(
                          controller: _projDescController,
                          maxLines: 2,
                          decoration: const InputDecoration(labelText: "Short Description"),
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton(
                          onPressed: _isSaving ? null : _addStructuredProject,
                          child: const Text("Add Detailed Project"),
                        ),
                        const SizedBox(height: 12),
                        if ((docData['structuredProjects'] as List?)?.isNotEmpty ?? false)
                          Column(
                            children: (docData['structuredProjects'] as List).map<Widget>((p) {
                              final proj = Map<String, dynamic>.from(p as Map);
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(proj['title'] ?? "", style: const TextStyle(fontWeight: FontWeight.bold)),
                                subtitle: Text(proj['description'] ?? ""),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                                  onPressed: () => _removeStructuredProject(proj),
                                ),
                              );
                            }).toList(),
                          )
                      ],
                    ),
                  ),
                ),

                _sectionCard(
                    title: "Papers Presented",
                    controller: _paperController,
                    fieldKey: "papers",
                    docData: docData),
                _sectionCard(
                    title: "Quiz Competitions",
                    controller: _quizController,
                    fieldKey: "quizCompetitions",
                    docData: docData),
                _sectionCard(
                    title: "Projects (Simple List)",
                    controller: _projectController,
                    fieldKey: "projects",
                    docData: docData),
                _sectionCard(
                    title: "Industrial Visits",
                    controller: _visitController,
                    fieldKey: "industrialVisits",
                    docData: docData),
                _sectionCard(
                    title: "Industrial Training",
                    controller: _trainingController,
                    fieldKey: "industrialTraining",
                    docData: docData),
                _sectionCard(
                    title: "Software Studied",
                    controller: _softwareController,
                    fieldKey: "softwareStudied",
                    docData: docData),
                _sectionCard(
                    title: "Technical Symposia",
                    controller: _sympoController,
                    fieldKey: "technicalSymposia",
                    docData: docData),
                _sectionCard(
                    title: "Other Achievements",
                    controller: _otherController,
                    fieldKey: "otherAchievements",
                    docData: docData),


                // Certificates
                Card(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Certificates (Drive/OneDrive Links)",
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        TextField(
                          controller: _certTitleController,
                          decoration: const InputDecoration(
                              labelText: "Certificate Title"),
                        ),
                        TextField(
                          controller: _certLinkController,
                          decoration:
                              const InputDecoration(labelText: "Paste Link"),
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton(
                          onPressed: _isSaving ? null : _addCertificate,
                          child: const Text("Add Certificate"),
                        ),
                        const SizedBox(height: 8),
                        if (certificates.isNotEmpty)
                          Column(
                            children: certificates.map<Widget>((c) {
                              final cert = Map<String, dynamic>.from(c as Map);
                              return ListTile(
                                title: Text(cert['title'] ?? "Certificate"),
                                subtitle: Text(cert['url'] ?? ""),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete),
                                  onPressed: () => _removeCertificate(cert),
                                ),
                              );
                            }).toList(),
                          )
                        else
                          const Text("No certificates added",
                              style: TextStyle(color: Colors.black54)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
      ),
    );
  }
}
