import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../models/task_model.dart';
import '../../services/task_service.dart';
import '../../widgets/skeleton_loader.dart';

class StudentTaskScreen extends StatefulWidget {
  final String? studentId;

  const StudentTaskScreen({super.key, this.studentId});

  @override
  State<StudentTaskScreen> createState() => _StudentTaskScreenState();
}

class _StudentTaskScreenState extends State<StudentTaskScreen> {
  final _taskService = TaskService();
  String? _uid;
  String? _dept;
  String? _year;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserMeta();
  }

  Future<void> _loadUserMeta() async {
    final user = FirebaseAuth.instance.currentUser!;
    _uid = widget.studentId ?? user.uid;
    
    final studentDoc = await FirebaseFirestore.instance.collection('students').doc(_uid).get();
    if (studentDoc.exists) {
      final data = studentDoc.data()!;
      _dept = data['department'];
      
      final int admissionYear = (data['admissionYear'] is int) ? data['admissionYear'] : int.tryParse(data['admissionYear'].toString()) ?? 0;
      if (admissionYear != 0) {
        final now = DateTime.now();
        int yearDiff = now.year - admissionYear;
        if (now.month < 6) yearDiff -= 1;
        int currentYear = yearDiff + 1;
        if (currentYear <= 0) _year = 'Not Started';
        else if (currentYear > 4) _year = 'Passed Out';
        else _year = '$currentYear';
      } else {
        _year = 'N/A';
      }
    }
    
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text("My Tasks & Documents"), backgroundColor: Colors.blueAccent),
        body: ListView.builder(
          itemCount: 3,
          itemBuilder: (_, __) => const SkeletonCard(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("My Tasks & Documents"),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<Task>>(
        stream: _taskService.getTasksForStudent(_uid!, _dept ?? '', _year ?? ''),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return ListView.builder(
              itemCount: 3,
              itemBuilder: (_, __) => const SkeletonCard(),
            );
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("No tasks assigned yet."));
          }

          final tasks = snapshot.data!;
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: tasks.length,
            itemBuilder: (context, index) => _buildTaskItem(tasks[index]),
          );
        },
      ),
    );
  }

  Widget _buildTaskItem(Task task) {
    return StreamBuilder<TaskResponse?>(
      stream: _taskService.getTaskResponse(task.id, _uid!),
      builder: (context, resSnap) {
        final response = resSnap.data;
        final status = response?.status ?? 'new';
        
        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Column(
            children: [
              ListTile(
                title: Text(task.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text("From: ${task.creatorName} (${task.creatorRole})"),
                trailing: _getStatusBadge(status),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(task.description, style: TextStyle(color: Colors.grey.shade600)),
                    if (task.deadline != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Text("Deadline: ${DateFormat('dd MMM yyyy').format(task.deadline!)}", 
                          style: TextStyle(color: Colors.red.shade400, fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    const SizedBox(height: 12),
                    if (task.driveLink != null)
                      ElevatedButton.icon(
                        icon: const Icon(Icons.link, size: 18),
                        label: const Text("Reference Materials"),
                        onPressed: () {}, // Open drive link
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue.shade50,
                          foregroundColor: Colors.blue.shade700,
                          elevation: 0,
                        ),
                      ),
                  ],
                ),
              ),
              const Divider(),
              if (status == 'verified')
                ListTile(
                  leading: const Icon(Icons.check_circle, color: Colors.green),
                  title: const Text("Task Verified", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                  subtitle: response?.feedback != null ? Text("Feedback: ${response!.feedback}") : null,
                )
              else
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: TextButton(
                    onPressed: () => _showSubmitDialog(task, response),
                    child: Text(status == 'new' ? "Submit Task" : "Update Submission"),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _getStatusBadge(String status) {
    Color color;
    String label;
    switch (status) {
      case 'new': color = Colors.blue; label = "NEW"; break;
      case 'done': color = Colors.orange; label = "SUBMITTED"; break;
      case 'verified': color = Colors.green; label = "VERIFIED"; break;
      default: color = Colors.grey; label = status.toUpperCase();
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
      child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 10)),
    );
  }

  void _showSubmitDialog(Task task, TaskResponse? existing) {
    final linkController = TextEditingController(text: existing?.submissionLink);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Submit Task: ${task.title}"),
        content: TextField(
          controller: linkController,
          decoration: const InputDecoration(labelText: "Submission Link (Google Drive/GitHub)", hintText: "https://..."),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              if (linkController.text.isEmpty) return;
              
              final user = FirebaseAuth.instance.currentUser!;
              final studentDoc = await FirebaseFirestore.instance.collection('students').doc(_uid).get();
              final studentName = studentDoc.data()?['name'] ?? 'Student';

              final response = TaskResponse(
                id: existing?.id ?? '',
                taskId: task.id,
                studentId: _uid!,
                studentName: studentName,
                submissionLink: linkController.text.trim(),
                status: 'done',
                submittedAt: DateTime.now(),
              );

              await _taskService.submitTaskResponse(response);
              if (mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Task submitted!")));
              }
            },
            child: const Text("Submit"),
          ),
        ],
      ),
    );
  }
}
