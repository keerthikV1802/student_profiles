import 'package:cloud_firestore/cloud_firestore.dart';

class PerformanceAppraisalEntry {
  final String id;
  final String category;
  final String details;
  final String description;
  final String? documentLink;
  final String semester;
  final DateTime timestamp;
  final String studentId;

  PerformanceAppraisalEntry({
    required this.id,
    required this.category,
    required this.details,
    required this.description,
    this.documentLink,
    required this.semester,
    required this.timestamp,
    required this.studentId,
  });

  Map<String, dynamic> toMap() {
    return {
      'category': category,
      'details': details,
      'description': description,
      'documentLink': documentLink,
      'semester': semester,
      'timestamp': FieldValue.serverTimestamp(),
      'studentId': studentId,
    };
  }

  factory PerformanceAppraisalEntry.fromMap(String id, Map<String, dynamic> map) {
    return PerformanceAppraisalEntry(
      id: id,
      category: map['category'] ?? '',
      details: map['details'] ?? '',
      description: map['description'] ?? '',
      documentLink: map['documentLink'],
      semester: map['semester'] ?? '',
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      studentId: map['studentId'] ?? '',
    );
  }
}
