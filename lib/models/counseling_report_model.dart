import 'package:cloud_firestore/cloud_firestore.dart';

class CounsellingReport {
  final String id;
  final DateTime date;
  final String reason;
  final String advice;
  final String status; // Not Satisfactory / Improving / Improved
  final String studentId;
  final DateTime timestamp;

  CounsellingReport({
    required this.id,
    required this.date,
    required this.reason,
    required this.advice,
    required this.status,
    required this.studentId,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'date': date,
      'reason': reason,
      'advice': advice,
      'status': status,
      'studentId': studentId,
      'timestamp': FieldValue.serverTimestamp(),
    };
  }

  factory CounsellingReport.fromMap(String id, Map<String, dynamic> map) {
    return CounsellingReport(
      id: id,
      date: (map['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      reason: map['reason'] ?? '',
      advice: map['advice'] ?? '',
      status: map['status'] ?? 'Improving',
      studentId: map['studentId'] ?? '',
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
