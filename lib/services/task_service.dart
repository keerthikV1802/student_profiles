import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/task_model.dart';

class TaskService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // 1. Create a Task
  Future<void> createTask(Task task) async {
    await _db.collection('tasks').add(task.toMap());
  }

  // 2. Fetch Tasks for a Student
  Stream<List<Task>> getTasksForStudent(String studentId, String dept, String year) {
    return _db.collection('tasks').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => Task.fromMap(doc.id, doc.data())).where((task) {
        if (task.targetType == 'all') return true;
        if (task.targetType == 'department' && task.targetDept == dept) {
          if (task.targetYear == null || task.targetYear == year || task.targetYear == 'All') return true;
        }
        if (task.targetType == 'individual' && task.targetId == studentId) return true;
        return false;
      }).toList();
    });
  }

  // 3. Fetch Tasks for a Faculty (Tasks they created or assigned to them)
  Stream<List<Task>> getTasksForFaculty(String facultyId) {
    return _db.collection('tasks')
        .where('creatorId', isEqualTo: facultyId)
        .snapshots()
        .map((snap) => snap.docs.map((doc) => Task.fromMap(doc.id, doc.data())).toList());
  }

  // 4. Submit Task Response
  Future<void> submitTaskResponse(TaskResponse response) async {
    final query = await _db.collection('task_responses')
        .where('taskId', isEqualTo: response.taskId)
        .where('studentId', isEqualTo: response.studentId)
        .get();

    if (query.docs.isEmpty) {
      await _db.collection('task_responses').add(response.toMap());
    } else {
      await _db.collection('task_responses').doc(query.docs.first.id).update(response.toMap());
    }
  }

  // 5. Get Task Status for a Student
  Stream<TaskResponse?> getTaskResponse(String taskId, String studentId) {
    return _db.collection('task_responses')
        .where('taskId', isEqualTo: taskId)
        .where('studentId', isEqualTo: studentId)
        .snapshots()
        .map((snap) {
          if (snap.docs.isEmpty) return null;
          return TaskResponse.fromMap(snap.docs.first.id, snap.docs.first.data() as Map<String, dynamic>);
        });
  }

  // 6. Get All Responses for a Task (for Creator)
  Stream<List<TaskResponse>> getTaskResponses(String taskId) {
    return _db.collection('task_responses')
        .where('taskId', isEqualTo: taskId)
        .snapshots()
        .map((snap) => snap.docs.map((doc) => TaskResponse.fromMap(doc.id, doc.data() as Map<String, dynamic>)).toList());
  }

  // 7. Verify Task Response
  Future<void> verifyTask(String responseId, String status, {String? feedback}) async {
    await _db.collection('task_responses').doc(responseId).update({
      'status': status,
      'feedback': feedback,
    });
  }
}
