import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/notice_model.dart';

class NoticePostScreen extends StatefulWidget {
  const NoticePostScreen({super.key});

  @override
  State<NoticePostScreen> createState() => _NoticePostScreenState();
}

class _NoticePostScreenState extends State<NoticePostScreen> {
  final _formKey = GlobalKey<FormState>();
  final titleController = TextEditingController();
  final contentController = TextEditingController();

  final List<String> _roles = ['Student', 'Faculty', 'Admin'];
  final List<String> _departments = ['All', 'CSE', 'ECE', 'EEE', 'MECH', 'CIVIL', 'IT', 'AI&DS'];
  final List<String> _years = ['All', '1', '2', '3', '4'];

  List<String> selectedRoles = [];
  List<String> selectedDepts = ['All'];
  List<String> selectedYears = ['All'];

  bool isPosting = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: CustomScrollView(
        slivers: [
          // Premium Gradient Header
          SliverAppBar(
            expandedHeight: 120,
            floating: false,
            pinned: true,
            backgroundColor: const Color(0xFF00695C),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF00695C), Color(0xFF00897B), Color(0xFF26A69A)],
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(56, 20, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          "Post Notice",
                          style: GoogleFonts.outfit(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Create and publish a new notice",
                          style: GoogleFonts.outfit(fontSize: 14, color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionTitle("Notice Content"),
                    _buildCard([
                      TextFormField(
                        controller: titleController,
                        style: GoogleFonts.outfit(),
                        decoration: _inputDecoration("Title", Icons.title_rounded),
                        validator: (v) => v!.isEmpty ? "Required" : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: contentController,
                        maxLines: 5,
                        style: GoogleFonts.outfit(),
                        decoration: _inputDecoration("Content", Icons.description_outlined),
                        validator: (v) => v!.isEmpty ? "Required" : null,
                      ),
                    ]),

                    const SizedBox(height: 24),
                    _buildSectionTitle("Target Audience"),
                    
                    _buildSelectionCard("Roles", _roles, selectedRoles, (val) {
                      setState(() {
                        if (selectedRoles.contains(val)) {
                          selectedRoles.remove(val);
                        } else {
                          selectedRoles.add(val);
                        }
                      });
                    }),

                    const SizedBox(height: 16),
                    _buildSelectionCard("Departments", _departments, selectedDepts, (val) {
                      setState(() {
                        if (val == 'All') {
                          selectedDepts = ['All'];
                        } else {
                          selectedDepts.remove('All');
                          if (selectedDepts.contains(val)) {
                            selectedDepts.remove(val);
                            if (selectedDepts.isEmpty) selectedDepts = ['All'];
                          } else {
                            selectedDepts.add(val);
                          }
                        }
                      });
                    }),

                    const SizedBox(height: 16),
                    _buildSelectionCard("Years (For Students)", _years, selectedYears, (val) {
                      setState(() {
                        if (val == 'All') {
                          selectedYears = ['All'];
                        } else {
                          selectedYears.remove('All');
                          if (selectedYears.contains(val)) {
                            selectedYears.remove(val);
                            if (selectedYears.isEmpty) selectedYears = ['All'];
                          } else {
                            selectedYears.add(val);
                          }
                        }
                      });
                    }),

                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: isPosting ? null : _postNotice,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00695C),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 0,
                        ),
                        child: isPosting
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.send_rounded, size: 20),
                                  const SizedBox(width: 8),
                                  Text("Publish Notice", style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w600)),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey.shade800),
      ),
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _buildSelectionCard(String title, List<String> options, List<String> selected, Function(String) onToggle) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.people_outline_rounded, size: 18, color: const Color(0xFF00695C)),
              const SizedBox(width: 8),
              Text(title, style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: Colors.grey.shade800)),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: options.map((opt) {
              final isSelected = selected.contains(opt);
              return FilterChip(
                label: Text(opt, style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                )),
                selected: isSelected,
                onSelected: (_) => onToggle(opt),
                selectedColor: const Color(0xFF00695C).withOpacity(0.15),
                backgroundColor: Colors.grey.shade100,
                labelStyle: TextStyle(
                  color: isSelected ? const Color(0xFF00695C) : Colors.grey.shade600,
                ),
                checkmarkColor: const Color(0xFF00695C),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: isSelected ? const Color(0xFF00695C) : Colors.transparent,
                    width: 1.5,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: GoogleFonts.outfit(color: Colors.grey.shade500),
      prefixIcon: Icon(icon, color: const Color(0xFF00695C)),
      filled: true,
      fillColor: Colors.grey.shade50,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF00695C), width: 2),
      ),
    );
  }

  Future<void> _postNotice() async {
    if (!_formKey.currentState!.validate()) return;

    if (selectedRoles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Please select at least one role", style: GoogleFonts.outfit()),
          backgroundColor: Colors.red.shade400,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    setState(() => isPosting = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user!.uid).get();
      final posterName = userDoc.data()?['name'] ?? "Staff";
      final posterRole = userDoc.data()?['role'] ?? "faculty";

      final notice = Notice(
        id: '',
        title: titleController.text.trim(),
        content: contentController.text.trim(),
        posterId: user.uid,
        posterName: posterName,
        posterRole: posterRole,
        timestamp: DateTime.now(),
        targetRoles: selectedRoles,
        targetDepts: selectedDepts.contains('All') ? [] : selectedDepts,
        targetYears: selectedYears.contains('All') ? [] : selectedYears,
      );

      await FirebaseFirestore.instance.collection('notices').add(notice.toMap());

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white),
                const SizedBox(width: 8),
                Text("Notice published successfully!", style: GoogleFonts.outfit()),
              ],
            ),
            backgroundColor: const Color(0xFF00695C),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Failed to post: $e", style: GoogleFonts.outfit()),
            backgroundColor: Colors.red.shade400,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => isPosting = false);
    }
  }
}
