import 'package:cloud_firestore/cloud_firestore.dart';

class Task {
  final String id;
  final String title;
  final String description;
  final String? driveLink;
  final String creatorId;
  final String creatorRole;
  final String creatorName;
  final String targetType; // 'all', 'department', 'individual'
  final String? targetDept;
  final String? targetYear;
  final String? targetId; // specific student or faculty UID
  final DateTime createdAt;
  final DateTime? deadline;

  Task({
    required this.id,
    required this.title,
    required this.description,
    this.driveLink,
    required this.creatorId,
    required this.creatorRole,
    required this.creatorName,
    required this.targetType,
    this.targetDept,
    this.targetYear,
    this.targetId,
    required this.createdAt,
    this.deadline,
  });

  factory Task.fromMap(String id, Map<String, dynamic> data) {
    return Task(
      id: id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      driveLink: data['driveLink'],
      creatorId: data['creatorId'] ?? '',
      creatorRole: data['creatorRole'] ?? '',
      creatorName: data['creatorName'] ?? '',
      targetType: data['targetType'] ?? 'all',
      targetDept: data['targetDept'],
      targetYear: data['targetYear'],
      targetId: data['targetId'],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      deadline: data['deadline'] != null ? (data['deadline'] as Timestamp).toDate() : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'driveLink': driveLink,
      'creatorId': creatorId,
      'creatorRole': creatorRole,
      'creatorName': creatorName,
      'targetType': targetType,
      'targetDept': targetDept,
      'targetYear': targetYear,
      'targetId': targetId,
      'createdAt': FieldValue.serverTimestamp(),
      'deadline': deadline != null ? Timestamp.fromDate(deadline!) : null,
    };
  }
}

class TaskResponse {
  final String id;
  final String taskId;
  final String studentId;
  final String studentName;
  final String submissionLink;
  final String status; // 'pending', 'done', 'verified'
  final DateTime submittedAt;
  final String? feedback;

  TaskResponse({
    required this.id,
    required this.taskId,
    required this.studentId,
    required this.studentName,
    required this.submissionLink,
    required this.status,
    required this.submittedAt,
    this.feedback,
  });

  factory TaskResponse.fromMap(String id, Map<String, dynamic> data) {
    return TaskResponse(
      id: id,
      taskId: data['taskId'] ?? '',
      studentId: data['studentId'] ?? '',
      studentName: data['studentName'] ?? '',
      submissionLink: data['submissionLink'] ?? '',
      status: data['status'] ?? 'pending',
      submittedAt: (data['submittedAt'] as Timestamp).toDate(),
      feedback: data['feedback'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'taskId': taskId,
      'studentId': studentId,
      'studentName': studentName,
      'submissionLink': submissionLink,
      'status': status,
      'submittedAt': FieldValue.serverTimestamp(),
      'feedback': feedback,
    };
  }
}
