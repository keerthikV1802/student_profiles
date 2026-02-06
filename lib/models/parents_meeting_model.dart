import 'package:cloud_firestore/cloud_firestore.dart';

class ParentsMeetingReport {
  final String id;
  final DateTime date;
  final String reason;
  final String discussion;
  final String recommendation;
  final String signature; // Can be a name or "Signed" note
  final String studentId;
  final DateTime timestamp;

  ParentsMeetingReport({
    required this.id,
    required this.date,
    required this.reason,
    required this.discussion,
    required this.recommendation,
    required this.signature,
    required this.studentId,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'date': date,
      'reason': reason,
      'discussion': discussion,
      'recommendation': recommendation,
      'signature': signature,
      'studentId': studentId,
      'timestamp': FieldValue.serverTimestamp(),
    };
  }

  factory ParentsMeetingReport.fromMap(String id, Map<String, dynamic> map) {
    return ParentsMeetingReport(
      id: id,
      date: (map['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      reason: map['reason'] ?? '',
      discussion: map['discussion'] ?? '',
      recommendation: map['recommendation'] ?? '',
      signature: map['signature'] ?? '',
      studentId: map['studentId'] ?? '',
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
