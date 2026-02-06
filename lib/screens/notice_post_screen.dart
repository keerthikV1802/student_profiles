import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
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
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text("Post New Notice", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.blueGrey.shade900,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle("Notice Content"),
              _buildCard([
                TextFormField(
                  controller: titleController,
                  decoration: _inputDecoration("Title", Icons.title),
                  validator: (v) => v!.isEmpty ? "Required" : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: contentController,
                  maxLines: 5,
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
                height: 55,
                child: ElevatedButton(
                  onPressed: isPosting ? null : _postNotice,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: isPosting
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text("Publish Notice", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey.shade500, letterSpacing: 1.2),
      ),
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(children: children),
    );
  }

  Widget _buildSelectionCard(String title, List<String> options, List<String> selected, Function(String) onToggle) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: options.map((opt) {
              final isSelected = selected.contains(opt);
              return ChoiceChip(
                label: Text(opt),
                selected: isSelected,
                onSelected: (_) => onToggle(opt),
                selectedColor: Colors.blueAccent.withOpacity(0.2),
                labelStyle: TextStyle(
                  color: isSelected ? Colors.blueAccent : Colors.grey.shade700,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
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
      prefixIcon: Icon(icon, color: Colors.blueAccent.shade200, size: 20),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade100)),
      filled: true,
      fillColor: Colors.grey.shade50,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    );
  }

  Future<void> _postNotice() async {
    if (!_formKey.currentState!.validate()) return;
    if (selectedRoles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please select at least one role")));
      return;
    }

    setState(() => isPosting = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      // Fetch poster data - we need role and name
      // Poster could be in users(principal), hod(hod), or faculty(faculty)
      // Fetch profile from central 'users' collection first (safe for all roles)
      var userDoc = await FirebaseFirestore.instance.collection('users').doc(user?.uid).get();
      String role = userDoc.data()?['role'] ?? "student";
      String posterName = userDoc.data()?['name'] ?? "User";
      String posterRole = "Unknown";
      
      if (role == "admin") {
        var doc = await FirebaseFirestore.instance.collection('hod').doc(user?.uid).get();
        if (doc.exists) {
          posterName = doc.data()?['name'] ?? posterName;
          posterRole = "Admin";
        }
      } else if (role == "faculty") {
        var doc = await FirebaseFirestore.instance.collection('faculty').doc(user?.uid).get();
        if (doc.exists) {
          posterName = doc.data()?['name'] ?? posterName;
          posterRole = "Faculty";
        }
      } else if (role == "principal") {
        posterName = userDoc.data()?['name'] ?? "Principal";
        posterRole = "Principal";
      }

      await FirebaseFirestore.instance.collection('notices').add({
        'title': titleController.text.trim(),
        'content': contentController.text.trim(),
        'posterId': user?.uid,
        'posterName': posterName,
        'posterRole': posterRole,
        'timestamp': FieldValue.serverTimestamp(),
        'targetRoles': selectedRoles,
        'targetDepts': selectedDepts,
        'targetYears': selectedYears,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Notice published successfully"), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => isPosting = false);
    }
  }
}
