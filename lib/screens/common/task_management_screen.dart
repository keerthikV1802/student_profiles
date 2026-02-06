import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../models/task_model.dart';
import '../../services/task_service.dart';
import '../../widgets/skeleton_loader.dart';

class TaskManagementScreen extends StatefulWidget {
  const TaskManagementScreen({super.key});

  @override
  State<TaskManagementScreen> createState() => _TaskManagementScreenState();
}

class _TaskManagementScreenState extends State<TaskManagementScreen> {
  final _taskService = TaskService();
  final _uid = FirebaseAuth.instance.currentUser!.uid;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Manage Tasks"),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<Task>>(
        stream: _taskService.getTasksForFaculty(_uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return ListView.builder(
              itemCount: 3,
              itemBuilder: (_, __) => const SkeletonCard(),
            );
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("You haven't assigned any tasks yet."));
          }

          final tasks = snapshot.data!;
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: tasks.length,
            itemBuilder: (context, index) {
              final task = tasks[index];
              return _buildTaskCard(task);
            },
          );
        },
      ),
    );
  }

  Widget _buildTaskCard(Task task) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: ExpansionTile(
        title: Text(task.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        subtitle: Text("Target: ${task.targetType}${task.targetDept != null ? ' - ${task.targetDept}' : ''}"),
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Description:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey.shade700)),
                Text(task.description),
                const SizedBox(height: 10),
                if (task.deadline != null)
                  Text("Deadline: ${DateFormat('dd MMM yyyy').format(task.deadline!)}", 
                    style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                const Divider(height: 30),
                const Text("Submissions:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 10),
                StreamBuilder<List<TaskResponse>>(
                  stream: _taskService.getTaskResponses(task.id),
                  builder: (context, snap) {
                    if (!snap.hasData) {
                      return ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: 2,
                        itemBuilder: (_, __) => const SkeletonListTile(),
                      );
                    }
                    if (snap.data!.isEmpty) return const Text("No submissions yet.");

                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: snap.data!.length,
                      itemBuilder: (context, i) {
                        final res = snap.data![i];
                        return ListTile(
                          title: Text(res.studentName),
                          subtitle: Text("Status: ${res.status.toUpperCase()}"),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove_red_eye, color: Colors.blue),
                                onPressed: () {
                                  // Open link
                                },
                              ),
                              if (res.status == 'done')
                                IconButton(
                                  icon: const Icon(Icons.check_circle, color: Colors.green),
                                  onPressed: () => _verifyResponse(res.id, 'verified'),
                                ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _verifyResponse(String responseId, String status) async {
    await _taskService.verifyTask(responseId, status);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Task verified!")));
    }
  }
}
