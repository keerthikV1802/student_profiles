 import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:new_app/screens/student_home.dart';
import 'package:new_app/screens/student/co_curr_act_screen.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class ResumeBuilderScreen extends StatefulWidget {
  const ResumeBuilderScreen({super.key});

  @override
  State<ResumeBuilderScreen> createState() => _ResumeBuilderScreenState();
}

class _ResumeBuilderScreenState extends State<ResumeBuilderScreen> {
  final user = FirebaseAuth.instance.currentUser;
  Map<String, dynamic> studentData = {};
  Map<String, dynamic> coCurricularData = {};
  bool isLoading = true;
  int selectedTemplate = 0; // track which template user selected

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    if (user == null) return;

    final studentSnap = await FirebaseFirestore.instance
        .collection('students')
        .doc(user!.uid)
        .get();

    final coCurricularSnap = await FirebaseFirestore.instance
        .collection('students')
        .doc(user!.uid)
        .collection('coCurricular')
        .doc('details')
        .get();

    setState(() {
      studentData = studentSnap.data() ?? {};
      coCurricularData = coCurricularSnap.data() ?? {};
      isLoading = false;
    });
  }

  Future<Uint8List> _buildPdf(PdfPageFormat format) async {
    final pdf = pw.Document();

    // Choose template mapping
    pw.Widget content;
    switch (selectedTemplate) {
      case 0:
        content = _template1(); // Chronological
        break;
      case 1:
        content = _template2(); // Functional
        break;
      case 2:
        content = _template3(); // Combination
        break;
      case 3:
      default:
        content = _template4(); // ATS Standard
        break;
    }

    pdf.addPage(pw.Page(
      pageFormat: format,
      build: (context) => content,
    ));

    return pdf.save();
  }

  // Template 1: Modern with real student + co-curricular data
// Template 1: Chronological Format (Reverse-Chronological)
pw.Widget _template1() {
  final prof = coCurricularData['professional'] as Map<String, dynamic>? ?? {};
  final photoBase64 = studentData['photo'] as String?;
  final structuredProjs = coCurricularData['structuredProjects'] as List? ?? [];
  final internships = coCurricularData['internship'] as Map? ?? {};
  
  Uint8List? photoBytes;
  if (photoBase64 != null) {
    try {
      String clean = photoBase64.contains(',') ? photoBase64.split(',').last : photoBase64;
      photoBytes = base64Decode(clean.trim());
    } catch (e) {
      print("Error decoding photo for resume: $e");
    }
  }

  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      // Header Section
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(studentData['name'] ?? 'Student Name',
                    style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: PdfColors.blueGrey900)),
                pw.SizedBox(height: 4),
                pw.Text("${studentData['department'] ?? ''} | ${studentData['registerNo'] ?? ''}",
                    style: pw.TextStyle(fontSize: 12, color: PdfColors.grey700)),
                pw.SizedBox(height: 8),
                pw.Text("${studentData['email'] ?? ''} | ${studentData['phone'] ?? ''}", style: const pw.TextStyle(fontSize: 10)),
                if (prof['linkedin'] != null || prof['github'] != null)
                  pw.Text("${prof['linkedin'] ?? ''}  ${prof['github'] ?? ''}", style: const pw.TextStyle(fontSize: 10, color: PdfColors.blue)),
              ],
            ),
          ),
          if (photoBytes != null)
            pw.Container(
              width: 80,
              height: 80,
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey300, width: 2),
              ),
              child: pw.Image(pw.MemoryImage(photoBytes), fit: pw.BoxFit.cover),
            ),
        ],
      ),
      pw.SizedBox(height: 15),
      pw.Divider(color: PdfColors.blueGrey100, thickness: 1),

      // Career Objective
      if (prof['objective'] != null) ...[
        _sectionHeader("Professional Summary"),
        pw.Text(prof['objective'], style: const pw.TextStyle(fontSize: 10, lineSpacing: 1.5)),
        pw.SizedBox(height: 12),
      ],

      // EXPERIENCE (Primary focus for Chronological)
      if (internships.isNotEmpty) ...[
        _sectionHeader("Experience / Internships"),
        _buildInternshipItem(
          internships['company'] ?? '',
          internships['role'] ?? '',
          internships['duration'] ?? '',
        ),
        pw.SizedBox(height: 12),
      ],

      // EDUCATION (Timeline focus)
      _sectionHeader("Education"),
      if (coCurricularData['education'] != null)
        _buildEduItem(
          coCurricularData['education']['degree'] ?? '',
          coCurricularData['education']['institution'] ?? '',
          coCurricularData['education']['yearOfPassing']?.toString() ?? '',
          "CGPA: ${coCurricularData['education']['cgpa'] ?? ''}",
        ),
      _buildEduItem(
        "Standard XII (${studentData['educationStream'] ?? 'HSC'})",
        studentData['std12School'] ?? 'School',
        studentData['std12Year']?.toString() ?? '',
        "Total: ${studentData['std12Total'] ?? ''}",
      ),
      _buildEduItem(
        "Standard X",
        studentData['std10School'] ?? 'School',
        studentData['std10Year']?.toString() ?? '',
        "Result: ${studentData['std10Marks'] ?? ''}%",
      ),

      pw.SizedBox(height: 12),

      // PROJECTS
      if (structuredProjs.isNotEmpty) ...[
        _sectionHeader("Key Projects"),
        ...structuredProjs.map((p) {
          final proj = Map<String, dynamic>.from(p as Map);
          return pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 8),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(proj['title'] ?? '', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                pw.Text(proj['description'] ?? '', style: const pw.TextStyle(fontSize: 9)),
              ],
            ),
          );
        }).toList(),
        pw.SizedBox(height: 10),
      ],

      // SKILLS
      _buildSkillSection(coCurricularData['technicalSkills'], coCurricularData['softSkills']),
    ],
  );
}

pw.Widget _sectionHeader(String title) {
  return pw.Padding(
    padding: const pw.EdgeInsets.only(top: 10, bottom: 4),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(title, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.blueGrey800)),
        pw.Container(height: 1, color: PdfColors.blueGrey50),
      ],
    ),
  );
}

pw.Widget _buildSkillSection(dynamic tech, dynamic soft) {
  final tList = tech as List? ?? [];
  final sList = soft as List? ?? [];
  if (tList.isEmpty && sList.isEmpty) return pw.SizedBox();
  return pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      if (tList.isNotEmpty) pw.Expanded(child: _buildSkillList("Technical Skills", tList)),
      if (tList.isNotEmpty && sList.isNotEmpty) pw.SizedBox(width: 20),
      if (sList.isNotEmpty) pw.Expanded(child: _buildSkillList("Soft Skills", sList)),
    ],
  );
}

pw.Widget _buildCompactListSection(String title, List items) {
  final filtered = items.where((e) => e != null && e.toString().isNotEmpty).toList();
  if (filtered.isEmpty) return pw.SizedBox();
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(title, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
      pw.Padding(
        padding: const pw.EdgeInsets.only(left: 4, top: 2, bottom: 6),
        child: pw.Text(filtered.map((e) => "• $e").join("  "), style: const pw.TextStyle(fontSize: 9)),
      ),
    ],
  );
}

pw.Widget _buildInternshipItem(String company, String role, String duration) {
  return pw.Container(
    margin: const pw.EdgeInsets.only(bottom: 8),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(company, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
            pw.Text(duration, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
          ],
        ),
        pw.Text(role, style: const pw.TextStyle(fontSize: 10)),
      ],
    ),
  );
}

pw.Widget _buildEduItem(String title, String inst, String year, String detail) {
  return pw.Container(
    margin: const pw.EdgeInsets.only(bottom: 8),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(title, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
            pw.Text(year, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
          ],
        ),
        pw.Text(inst, style: const pw.TextStyle(fontSize: 10)),
        pw.Text(detail, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey800)),
      ],
    ),
  );
}

pw.Widget _buildSkillList(String title, dynamic skills) {
  final list = skills as List? ?? [];
  if (list.isEmpty) return pw.SizedBox();
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(title, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
      pw.SizedBox(height: 4),
      pw.Text(list.join(", "), style: const pw.TextStyle(fontSize: 10)),
    ],
  );
}

pw.Widget _buildListSectionResume(String title, dynamic list) {
  final items = (list as List<dynamic>?) ?? [];
  if (items.isEmpty) return pw.SizedBox();
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 8),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(title, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
        pw.Text(items.map((e) => "• $e").join("  "), style: const pw.TextStyle(fontSize: 10)),
      ],
    ),
  );
}

// Helper function to render list sections
pw.Widget _buildListSection(String title, dynamic list) {
  final items = (list as List<dynamic>?) ?? [];
  if (items.isEmpty) {
    return pw.Text("- No $title");
  }
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(title, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: items.map<pw.Widget>((e) => pw.Text("• $e")).toList(),
      ),
      pw.SizedBox(height: 8),
    ],
  );
}


// Template 2: Classic
// Template 2: Functional Format (Skills-Based)
pw.Widget _template2() {
  final prof = coCurricularData['professional'] as Map<String, dynamic>? ?? {};
  final structuredProjs = coCurricularData['structuredProjects'] as List? ?? [];

  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.center,
    children: [
      // Header (Centered)
      pw.Text(studentData['name'] ?? 'Student Name',
          style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: PdfColors.blueGrey900)),
      pw.SizedBox(height: 4),
      pw.Text("${studentData['email'] ?? ''} | ${studentData['phone'] ?? ''}", style: const pw.TextStyle(fontSize: 10)),
      if (prof['linkedin'] != null || prof['github'] != null)
        pw.Text("${prof['linkedin'] ?? ''}  ${prof['github'] ?? ''}", style: const pw.TextStyle(fontSize: 10, color: PdfColors.blue700)),
      pw.Divider(thickness: 1, color: PdfColors.blueGrey100),

      // Summary
      if (prof['objective'] != null) ...[
        _sectionHeaderCenter("Professional Profile"),
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 20),
          child: pw.Text(prof['objective'], textAlign: pw.TextAlign.center, style: const pw.TextStyle(fontSize: 10, lineSpacing: 1.2)),
        ),
      ],

      // SKILLS (Primary focus for Functional)
      _sectionHeaderCenter("Core Competencies & Skills"),
      _buildSkillSection(coCurricularData['technicalSkills'], coCurricularData['softSkills']),
      pw.SizedBox(height: 10),

      // PROJECTS (High priority for Functional)
      if (structuredProjs.isNotEmpty) ...[
        _sectionHeaderCenter("Key Achievements & Projects"),
        ...structuredProjs.map((p) {
          final proj = Map<String, dynamic>.from(p as Map);
          return pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 8),
            child: pw.Column(
              children: [
                pw.Text(proj['title'] ?? '', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 30),
                  child: pw.Text(proj['description'] ?? '', textAlign: pw.TextAlign.center, style: const pw.TextStyle(fontSize: 9)),
                ),
              ],
            ),
          );
        }).toList(),
      ],

      // EDUCATION (Secondary focus for Functional - Compact)
      _sectionHeaderCenter("Education History"),
      if (coCurricularData['education'] != null)
        _buildEduItemClassic(
          coCurricularData['education']['degree'] ?? '',
          coCurricularData['education']['institution'] ?? '',
          coCurricularData['education']['yearOfPassing']?.toString() ?? '',
          "CGPA: ${coCurricularData['education']['cgpa'] ?? ''}",
        ),
      _buildEduItemClassic("Standard XII", studentData['std12School'] ?? '', studentData['std12Year']?.toString() ?? '', ""),
      
      // EXPERIENCE
      if (coCurricularData['internship'] != null && (coCurricularData['internship'] as Map).isNotEmpty) ...[
        _sectionHeaderCenter("Work History Overview"),
        pw.Text("${coCurricularData['internship']['role'] ?? ''} at ${coCurricularData['internship']['company'] ?? ''} (${coCurricularData['internship']['duration'] ?? ''})", 
            style: const pw.TextStyle(fontSize: 10)),
      ],
    ],
  );
}

// Template 4: Standard ATS Optimized (Single Column, Pure Text)
pw.Widget _template4() {
  final prof = coCurricularData['professional'] as Map<String, dynamic>? ?? {};
  final structuredProjs = coCurricularData['structuredProjects'] as List? ?? [];
  
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      // Name & Contact
      pw.Text(studentData['name']?.toUpperCase() ?? 'STUDENT NAME',
          style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 5),
      pw.Text("${studentData['email'] ?? ''} | ${studentData['phone'] ?? ''} | ${studentData['department'] ?? ''}"),
      if (prof['linkedin'] != null || prof['github'] != null)
        pw.Text("${prof['linkedin'] ?? ''} | ${prof['github'] ?? ''}"),
      
      pw.SizedBox(height: 15),

      // Summary
      if (prof['objective'] != null) ...[
        _atsHeader("PROFESSIONAL SUMMARY"),
        pw.Text(prof['objective'], style: const pw.TextStyle(fontSize: 10)),
        pw.SizedBox(height: 10),
      ],

      // Skills
      _atsHeader("TECHNICAL SKILLS"),
      pw.Text("• Core Skills: ${(coCurricularData['technicalSkills'] as List? ?? []).join(', ')}", style: const pw.TextStyle(fontSize: 10)),
      if ((coCurricularData['softSkills'] as List?)?.isNotEmpty ?? false)
        pw.Text("• Soft Skills: ${(coCurricularData['softSkills'] as List? ?? []).join(', ')}", style: const pw.TextStyle(fontSize: 10)),
      pw.SizedBox(height: 10),

      // Work/Internship
      if (coCurricularData['internship'] != null && (coCurricularData['internship'] as Map).isNotEmpty) ...[
        _atsHeader("EXPERIENCE"),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(coCurricularData['internship']['company'] ?? '', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.Text(coCurricularData['internship']['duration'] ?? ''),
          ],
        ),
        pw.Text(coCurricularData['internship']['role'] ?? '', style: pw.TextStyle(fontStyle: pw.FontStyle.italic)),
        pw.SizedBox(height: 10),
      ],

      // Projects
      if (structuredProjs.isNotEmpty) ...[
        _atsHeader("PROJECTS"),
        ...structuredProjs.map((p) {
          final proj = Map<String, dynamic>.from(p as Map);
          return pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 6),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(proj['title']?.toUpperCase() ?? '', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                pw.Text(proj['description'] ?? '', style: const pw.TextStyle(fontSize: 10)),
              ],
            ),
          );
        }).toList(),
      ],

      // Education
      _atsHeader("EDUCATION"),
      if (coCurricularData['education'] != null)
        _atsEduItem(
          coCurricularData['education']['institution'] ?? '',
          coCurricularData['education']['degree'] ?? '',
          coCurricularData['education']['yearOfPassing']?.toString() ?? '',
          "CGPA: ${coCurricularData['education']['cgpa'] ?? ''}",
        ),
      _atsEduItem(studentData['std12School'] ?? '', "Standard XII", studentData['std12Year']?.toString() ?? '', "Result: ${studentData['std12Total'] ?? ''}"),
      _atsEduItem(studentData['std10School'] ?? '', "Standard X", studentData['std10Year']?.toString() ?? '', "Result: ${studentData['std10Marks'] ?? ''}%"),
    ],
  );
}

pw.Widget _sectionHeaderCenter(String title) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 8),
    child: pw.Column(
      children: [
        pw.Text(title, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.blueGrey800)),
        pw.Container(width: 40, height: 1.5, color: PdfColors.blueGrey100),
      ],
    ),
  );
}

pw.Widget _atsHeader(String title) {
  return pw.Container(
    padding: const pw.EdgeInsets.only(top: 10, bottom: 2),
    margin: const pw.EdgeInsets.only(bottom: 5),
    decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: PdfColors.black, width: 0.5))),
    child: pw.Text(title, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
  );
}

pw.Widget _atsEduItem(String inst, String degree, String year, String detail) {
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 5),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text("$degree, $inst", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
            pw.Text(detail, style: const pw.TextStyle(fontSize: 9)),
          ],
        ),
        pw.Text(year, style: const pw.TextStyle(fontSize: 10)),
      ],
    ),
  );
}

pw.Widget _buildEduItemClassic(String title, String inst, String year, String detail) {
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 6),
    child: pw.Column(
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.center,
          children: [
            pw.Text(title, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
            pw.Text(" - $inst ($year)", style: const pw.TextStyle(fontSize: 10)),
          ],
        ),
        if (detail.isNotEmpty) pw.Text(detail, style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
      ],
    ),
  );
}

pw.Widget _buildProjectClassic(Map<String, dynamic> proj) {
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 6),
    child: pw.Column(
      children: [
        pw.Text(proj['title'] ?? '', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 20),
          child: pw.Text(proj['description'] ?? '', textAlign: pw.TextAlign.center, style: const pw.TextStyle(fontSize: 9)),
        ),
      ],
    ),
  );
}


// Template 3: Combination Format (Hybrid)
pw.Widget _template3() {
  final prof = coCurricularData['professional'] as Map<String, dynamic>? ?? {};
  final structuredProjs = coCurricularData['structuredProjects'] as List? ?? [];

  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      // Modern Header Bar
      pw.Container(
        width: double.infinity,
        decoration: const pw.BoxDecoration(
          color: PdfColors.blueGrey900,
          borderRadius: pw.BorderRadius.only(topLeft: pw.Radius.circular(4), topRight: pw.Radius.circular(4)),
        ),
        padding: const pw.EdgeInsets.all(15),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(studentData['name'] ?? 'Student Name',
                    style: pw.TextStyle(color: PdfColors.white, fontSize: 24, fontWeight: pw.FontWeight.bold)),
                pw.Text(studentData['department'] ?? '', style: const pw.TextStyle(color: PdfColors.white, fontSize: 12)),
              ],
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(studentData['email'] ?? '', style: const pw.TextStyle(color: PdfColors.white, fontSize: 10)),
                pw.Text(studentData['phone'] ?? '', style: const pw.TextStyle(color: PdfColors.white, fontSize: 10)),
              ],
            ),
          ],
        ),
      ),

      pw.SizedBox(height: 15),

      // SUMMARY (Skills Summary for Combination)
      if (prof['objective'] != null) ...[
        _sectionHeader("Profile & Skills Summary"),
        pw.Text(prof['objective'], style: const pw.TextStyle(fontSize: 10, lineSpacing: 1.5)),
        pw.SizedBox(height: 8),
      ],

      // HIGHLIGHTED SKILLS
      _buildSkillSection(coCurricularData['technicalSkills'], coCurricularData['softSkills']),
      pw.SizedBox(height: 12),

      // EXPERIENCE & TIMELINE
      if (coCurricularData['internship'] != null && (coCurricularData['internship'] as Map).isNotEmpty) ...[
        _sectionHeader("Internship & Practical Exposure"),
        _buildInternshipItem(
          coCurricularData['internship']['company'] ?? '',
          coCurricularData['internship']['role'] ?? '',
          coCurricularData['internship']['duration'] ?? '',
        ),
        pw.SizedBox(height: 12),
      ],

      // EDUCATION
      _sectionHeader("Academic Background"),
      if (coCurricularData['education'] != null)
        _buildEduItem(
          coCurricularData['education']['degree'] ?? '',
          coCurricularData['education']['institution'] ?? '',
          coCurricularData['education']['yearOfPassing']?.toString() ?? '',
          "CGPA: ${coCurricularData['education']['cgpa'] ?? ''}",
        ),
      _buildEduItem("Standard XII", studentData['std12School'] ?? '', studentData['std12Year']?.toString() ?? '', "Result: ${studentData['std12Total'] ?? ''}"),
      
      pw.SizedBox(height: 12),

      // KEY PROJECTS
      if (structuredProjs.isNotEmpty) ...[
        _sectionHeader("Applied Projects"),
        ...structuredProjs.take(2).map((p) {
          final proj = Map<String, dynamic>.from(p as Map);
          return pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 8),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(proj['title'] ?? '', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                pw.Text(proj['description'] ?? '', style: const pw.TextStyle(fontSize: 9)),
              ],
            ),
          );
        }).toList(),
      ],
    ],
  );
}



  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Resume Builder"),
      leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
  if (Navigator.canPop(context)) {
    Navigator.pop(context);
  } else {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => StudentHomeScreen(), // fallback
      ),
    );
  }
},



        ),
      ),
      body: Column(
  children: [
    // Info Note
    if ((coCurricularData['professional']?['objective'] ?? '').isEmpty)
      Container(
        width: double.infinity,
        color: Colors.orangeAccent.withOpacity(0.1),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 20),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                "Tip: Fill in your Professional Summary in Co-curricular Acts to make this resume look better!",
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.orange),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CoCurricularScreen())),
              child: const Text("Go Now", style: TextStyle(fontSize: 12)),
            ),
          ],
        ),
      ),

    // Template style label
    const Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          "Choose Format:",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.blueGrey),
        ),
      ),
    ),

    // Template selector row
    SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          ChoiceChip(
            label: const Text("Chronological"),
            selected: selectedTemplate == 0,
            onSelected: (_) => setState(() => selectedTemplate = 0),
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            label: const Text("Functional"),
            selected: selectedTemplate == 1,
            onSelected: (_) => setState(() => selectedTemplate = 1),
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            label: const Text("Combination"),
            selected: selectedTemplate == 2,
            onSelected: (_) => setState(() => selectedTemplate = 2),
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            label: const Text("ATS Standard"),
            selected: selectedTemplate == 3,
            onSelected: (_) => setState(() => selectedTemplate = 3),
          ),
        ],
      ),
    ),

    const SizedBox(height: 20),

    // ✅ Expanded makes PdfPreview take available height
    Expanded(
      child: PdfPreview(
        build: (format) => _buildPdf(format),
        canChangePageFormat: false,
        canChangeOrientation: false,
        canDebug: false,
        allowPrinting: false,
        allowSharing: false,
        actions: [], // removes bottom bar
      ),
    ),

    // ✅ Buttons at bottom
    Padding(
      padding: const EdgeInsets.all(12.0),
      child: Row(
        children: [
          // Share Button
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () async {
                final pdfBytes = await _buildPdf(PdfPageFormat.a4);
                await Printing.sharePdf(bytes: pdfBytes, filename: 'resume.pdf');
              },
              icon: const Icon(Icons.share),
              label: const Text("Share"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey.shade700,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 48),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Download Button
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () async {
                final pdfBytes = await _buildPdf(PdfPageFormat.a4);
                await Printing.layoutPdf(
                  onLayout: (format) async => pdfBytes,
                  name: 'resume.pdf',
                );
              },
              icon: const Icon(Icons.download),
              label: const Text("Download"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 48),
              ),
            ),
          ),
        ],
      ),
    ),
  ],
),

    );
  }
}
