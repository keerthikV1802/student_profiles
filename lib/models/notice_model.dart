import 'package:cloud_firestore/cloud_firestore.dart';

class Notice {
  final String id;
  final String title;
  final String content;
  final String posterId;
  final String posterName;
  final String posterRole;
  final DateTime timestamp;
  final List<String> targetRoles;
  final List<String> targetDepts;
  final List<String> targetYears;

  Notice({
    required this.id,
    required this.title,
    required this.content,
    required this.posterId,
    required this.posterName,
    required this.posterRole,
    required this.timestamp,
    required this.targetRoles,
    required this.targetDepts,
    required this.targetYears,
  });

  factory Notice.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Notice(
      id: doc.id,
      title: data['title'] ?? '',
      content: data['content'] ?? '',
      posterId: data['posterId'] ?? '',
      posterName: data['posterName'] ?? '',
      posterRole: data['posterRole'] ?? '',
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      targetRoles: List<String>.from(data['targetRoles'] ?? []),
      targetDepts: List<String>.from(data['targetDepts'] ?? []),
      targetYears: List<String>.from(data['targetYears'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'content': content,
      'posterId': posterId,
      'posterName': posterName,
      'posterRole': posterRole,
      'timestamp': FieldValue.serverTimestamp(),
      'targetRoles': targetRoles,
      'targetDepts': targetDepts,
      'targetYears': targetYears,
    };
  }
}
