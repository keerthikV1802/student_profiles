import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/task_model.dart';
import '../../services/task_service.dart';

class AssignTaskScreen extends StatefulWidget {
  const AssignTaskScreen({super.key});

  @override
  State<AssignTaskScreen> createState() => _AssignTaskScreenState();
}

class _AssignTaskScreenState extends State<AssignTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _driveLinkController = TextEditingController();
  
  String _targetType = 'department'; // 'all', 'department', 'individual'
  String _selectedDept = 'CSE';
  String _selectedYear = 'All';
  String _targetId = '';
  DateTime? _deadline;

  final List<String> _departments = ['CSE', 'ECE', 'EEE', 'MECH', 'CIVIL', 'IT', 'AI&DS'];
  final List<String> _years = ['All', '1', '2', '3', '4'];
  bool _isSubmitting = false;

  final _taskService = TaskService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Assign New Task"),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Task Details", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blueGrey.shade800)),
              const SizedBox(height: 15),
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: "Task Title",
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.title),
                ),
                validator: (val) => val?.isEmpty ?? true ? "Required" : null,
              ),
              const SizedBox(height: 15),
              TextFormField(
                controller: _descController,
                decoration: InputDecoration(
                  labelText: "Description",
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.description),
                ),
                maxLines: 3,
                validator: (val) => val?.isEmpty ?? true ? "Required" : null,
              ),
              const SizedBox(height: 15),
              TextFormField(
                controller: _driveLinkController,
                decoration: InputDecoration(
                  labelText: "Drive Link (Reference Material)",
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.link),
                  hintText: "https://drive.google.com/...",
                ),
              ),
              const SizedBox(height: 30),
              Text("Target Audience", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blueGrey.shade800)),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: _targetType,
                decoration: InputDecoration(
                  labelText: "Target Type",
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: const [
                  DropdownMenuItem(value: 'all', child: Text("All Students")),
                  DropdownMenuItem(value: 'department', child: Text("Specific Department/Year")),
                  DropdownMenuItem(value: 'individual', child: Text("Individual Student")),
                ],
                onChanged: (val) => setState(() => _targetType = val!),
              ),
              if (_targetType == 'department') ...[
                const SizedBox(height: 15),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedDept,
                        decoration: const InputDecoration(labelText: "Department"),
                        items: _departments.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                        onChanged: (val) => setState(() => _selectedDept = val!),
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedYear,
                        decoration: const InputDecoration(labelText: "Year"),
                        items: _years.map((y) => DropdownMenuItem(value: y, child: Text(y == 'All' ? 'All Years' : 'Year $y'))).toList(),
                        onChanged: (val) => setState(() => _selectedYear = val!),
                      ),
                    ),
                  ],
                ),
              ],
              if (_targetType == 'individual') ...[
                const SizedBox(height: 15),
                TextFormField(
                  decoration: InputDecoration(
                    labelText: "Student Register No. or UID",
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    prefixIcon: const Icon(Icons.person),
                    hintText: "e.g. 211221104001 or UID",
                  ),
                  onChanged: (val) => _targetId = val.trim(),
                  validator: (val) => _targetType == 'individual' && (val?.trim().isEmpty ?? true) ? "Required" : null,
                ),
              ],
              const SizedBox(height: 30),
              ListTile(
                title: Text(_deadline == null ? "Set Deadline" : "Deadline: ${_deadline!.day}/${_deadline!.month}/${_deadline!.year}"),
                leading: const Icon(Icons.calendar_today, color: Colors.orange),
                trailing: const Icon(Icons.chevron_right),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.grey.shade300),
                ),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now().add(const Duration(days: 1)),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked != null) setState(() => _deadline = picked);
                },
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submitTask,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isSubmitting
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text("Create and Assign Task", style: TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submitTask() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final user = FirebaseAuth.instance.currentUser!;
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      final userData = userDoc.data()!;

      String finalTargetId = _targetId;

      // New: Resolve Register Number to UID if targetType is individual
      if (_targetType == 'individual') {
        final studentSnap = await FirebaseFirestore.instance
            .collection('students')
            .where('registerNo', isEqualTo: _targetId)
            .limit(1)
            .get();

        if (studentSnap.docs.isNotEmpty) {
          finalTargetId = studentSnap.docs.first.id;
        } else {
          // If not found by Register No, check if it's a valid UID
          final uidDoc = await FirebaseFirestore.instance.collection('students').doc(_targetId).get();
          if (!uidDoc.exists) {
            throw "Student not found with Register No. or UID: $_targetId";
          }
        }
      }
      
      final task = Task(
        id: '', // Firestore will generate
        title: _titleController.text.trim(),
        description: _descController.text.trim(),
        driveLink: _driveLinkController.text.trim().isEmpty ? null : _driveLinkController.text.trim(),
        creatorId: user.uid,
        creatorRole: userData['role'] ?? 'faculty',
        creatorName: userData['name'] ?? 'Faculty',
        targetType: _targetType,
        targetDept: _targetType == 'department' ? _selectedDept : null,
        targetYear: _targetType == 'department' ? _selectedYear : null,
        targetId: _targetType == 'individual' ? finalTargetId : null,
        createdAt: DateTime.now(),
        deadline: _deadline,
      );

      await _taskService.createTask(task);
      
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Task assigned successfully!"), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }
}
