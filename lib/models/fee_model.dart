import 'package:cloud_firestore/cloud_firestore.dart';

class FeeRecord {
  final String id;
  final String studentId;
  final String academicYear;
  final int semester;
  final double totalFee;
  final double paidAmount;
  final double pendingAmount;
  final String status; // "paid", "partial", "pending"
  final String scholarship; // "none", "merit", "sc_st", "ebc", "sports", etc.
  final double scholarshipAmount;
  final String paymentMode; // "online", "cash", "dd", "upi"
  final String? transactionId;
  final DateTime? paidDate;
  final String? updatedBy;
  final DateTime? updatedAt;
  final String? remarks;

  FeeRecord({
    required this.id,
    required this.studentId,
    required this.academicYear,
    required this.semester,
    required this.totalFee,
    required this.paidAmount,
    required this.pendingAmount,
    required this.status,
    this.scholarship = "none",
    this.scholarshipAmount = 0,
    this.paymentMode = "cash",
    this.transactionId,
    this.paidDate,
    this.updatedBy,
    this.updatedAt,
    this.remarks,
  });

  factory FeeRecord.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return FeeRecord(
      id: doc.id,
      studentId: data['studentId'] ?? '',
      academicYear: data['academicYear'] ?? '',
      semester: data['semester'] ?? 1,
      totalFee: (data['totalFee'] ?? 0).toDouble(),
      paidAmount: (data['paidAmount'] ?? 0).toDouble(),
      pendingAmount: (data['pendingAmount'] ?? 0).toDouble(),
      status: data['status'] ?? 'pending',
      scholarship: data['scholarship'] ?? 'none',
      scholarshipAmount: (data['scholarshipAmount'] ?? 0).toDouble(),
      paymentMode: data['paymentMode'] ?? 'cash',
      transactionId: data['transactionId'],
      paidDate: (data['paidDate'] as Timestamp?)?.toDate(),
      updatedBy: data['updatedBy'],
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      remarks: data['remarks'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'studentId': studentId,
      'academicYear': academicYear,
      'semester': semester,
      'totalFee': totalFee,
      'paidAmount': paidAmount,
      'pendingAmount': pendingAmount,
      'status': status,
      'scholarship': scholarship,
      'scholarshipAmount': scholarshipAmount,
      'paymentMode': paymentMode,
      'transactionId': transactionId,
      'paidDate': paidDate != null ? Timestamp.fromDate(paidDate!) : null,
      'updatedBy': updatedBy,
      'updatedAt': FieldValue.serverTimestamp(),
      'remarks': remarks,
    };
  }

  // Get status color
  static String getStatusLabel(String status) {
    switch (status) {
      case 'paid':
        return 'Paid';
      case 'partial':
        return 'Partial';
      case 'pending':
        return 'Pending';
      default:
        return 'Unknown';
    }
  }

  // Get scholarship label
  static String getScholarshipLabel(String scholarship) {
    switch (scholarship.toLowerCase()) {
      case 'none':
        return 'No Scholarship';
      case 'g.s(7.5%)':
        return 'G.S (7.5%)';
      case 'fg':
        return 'First Graduate';
      case 'pmss':
        return 'PMSS';
      case 'bc':
        return 'BC';
      case 'mbc':
        return 'MBC';
      case 'pudhumai penn':
        return 'Pudhumai Penn';
      default:
        return scholarship;
    }
  }

  // Available scholarship types (matching student_details_screen)
  static List<String> get scholarshipTypes => [
    'None',
    'G.S(7.5%)',
    'FG',
    'PMSS',
    'BC',
    'MBC',
    'Pudhumai Penn',
  ];
}
