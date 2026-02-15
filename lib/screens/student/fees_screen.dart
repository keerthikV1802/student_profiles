import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../models/fee_model.dart';
import '../../widgets/skeleton_loader.dart';

class FeesScreen extends StatefulWidget {
  final String? studentId; // If null, use current user's ID
  final bool isViewOnly; // For admin viewing

  const FeesScreen({super.key, this.studentId, this.isViewOnly = false});

  @override
  State<FeesScreen> createState() => _FeesScreenState();
}

class _FeesScreenState extends State<FeesScreen> {
  late String _studentId;
  String? _studentName;
  String? _registerNo;
  String? _department;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _studentId = widget.studentId ?? FirebaseAuth.instance.currentUser!.uid;
    _loadStudentInfo();
  }

  Future<void> _loadStudentInfo() async {
    try {
      final doc = await FirebaseFirestore.instance.collection('students').doc(_studentId).get();
      if (doc.exists && mounted) {
        final data = doc.data()!;
        setState(() {
          _studentName = data['name'];
          _registerNo = data['registerNo'];
          _department = data['department'];
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: CustomScrollView(
        slivers: [
          // Premium Gradient App Bar
          SliverAppBar(
            expandedHeight: 180,
            pinned: true,
            backgroundColor: const Color(0xFF1E3A5F),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF1E3A5F), Color(0xFF2E5077), Color(0xFF4A7C9B)],
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          "Fee Details",
                          style: GoogleFonts.outfit(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _studentName ?? "Loading...",
                          style: GoogleFonts.outfit(
                            fontSize: 14,
                            color: Colors.white70,
                          ),
                        ),
                        if (_registerNo != null)
                          Text(
                            "$_registerNo • ${_department ?? ''}",
                            style: GoogleFonts.outfit(
                              fontSize: 12,
                              color: Colors.white54,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          ),

          // Summary Card
          SliverToBoxAdapter(
            child: _buildSummarySection(),
          ),

          // Fee Records
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
              child: Text(
                "PAYMENT HISTORY",
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey.shade600,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),

          // Fee Records List
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('students')
                .doc(_studentId)
                .collection('fees')
                .orderBy('academicYear', descending: true)
                .orderBy('semester', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      child: SkeletonCard(),
                    ),
                    childCount: 3,
                  ),
                );
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.receipt_long_outlined, size: 64, color: Colors.grey.shade300),
                        const SizedBox(height: 16),
                        Text(
                          "No fee records found",
                          style: GoogleFonts.outfit(color: Colors.grey.shade500, fontSize: 16),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "Fee details will appear here once added",
                          style: GoogleFonts.outfit(color: Colors.grey.shade400, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final records = snapshot.data!.docs.map((d) => FeeRecord.fromFirestore(d)).toList();

              return SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => _buildFeeCard(records[index]),
                    childCount: records.length,
                  ),
                ),
              );
            },
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }

  Widget _buildSummarySection() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('students')
          .doc(_studentId)
          .collection('fees')
          .snapshots(),
      builder: (context, snapshot) {
        double totalFees = 0;
        double totalPaid = 0;
        double totalPending = 0;
        double totalScholarship = 0;

        if (snapshot.hasData) {
          for (var doc in snapshot.data!.docs) {
            final data = doc.data() as Map<String, dynamic>;
            totalFees += (data['totalFee'] ?? 0).toDouble();
            totalPaid += (data['paidAmount'] ?? 0).toDouble();
            totalPending += (data['pendingAmount'] ?? 0).toDouble();
            totalScholarship += (data['scholarshipAmount'] ?? 0).toDouble();
          }
        }

        return Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(child: _summaryTile("Total Fees", totalFees, Colors.blueGrey)),
                  Container(width: 1, height: 50, color: Colors.grey.shade200),
                  Expanded(child: _summaryTile("Paid", totalPaid, Colors.green)),
                ],
              ),
              const SizedBox(height: 16),
              Container(height: 1, color: Colors.grey.shade100),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _summaryTile("Pending", totalPending, Colors.orange)),
                  Container(width: 1, height: 50, color: Colors.grey.shade200),
                  Expanded(child: _summaryTile("Scholarship", totalScholarship, Colors.purple)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _summaryTile(String label, double amount, Color color) {
    return Column(
      children: [
        Text(
          "₹${NumberFormat('#,##,###').format(amount)}",
          style: GoogleFonts.outfit(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  Widget _buildFeeCard(FeeRecord record) {
    Color statusColor;
    IconData statusIcon;
    Color statusBgColor;

    switch (record.status) {
      case 'paid':
        statusColor = Colors.green.shade700;
        statusBgColor = Colors.green.shade50;
        statusIcon = Icons.check_circle_rounded;
        break;
      case 'partial':
        statusColor = Colors.orange.shade700;
        statusBgColor = Colors.orange.shade50;
        statusIcon = Icons.timelapse_rounded;
        break;
      default:
        statusColor = Colors.red.shade700;
        statusBgColor = Colors.red.shade50;
        statusIcon = Icons.pending_rounded;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          leading: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: statusBgColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(statusIcon, color: statusColor, size: 24),
          ),
          title: Text(
            "${record.academicYear} • Sem ${record.semester}",
            style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          subtitle: Text(
            "₹${NumberFormat('#,##,###').format(record.pendingAmount)} pending",
            style: GoogleFonts.outfit(fontSize: 13, color: Colors.grey.shade600),
          ),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: statusBgColor,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              FeeRecord.getStatusLabel(record.status),
              style: GoogleFonts.outfit(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: statusColor,
              ),
            ),
          ),
          children: [
            _detailRow("Total Fee", "₹${NumberFormat('#,##,###').format(record.totalFee)}"),
            _detailRow("Paid Amount", "₹${NumberFormat('#,##,###').format(record.paidAmount)}"),
            if (record.scholarshipAmount > 0) ...[
              _detailRow("Scholarship", FeeRecord.getScholarshipLabel(record.scholarship)),
              _detailRow("Scholarship Amount", "- ₹${NumberFormat('#,##,###').format(record.scholarshipAmount)}"),
            ],
            _detailRow("Payment Mode", record.paymentMode.toUpperCase()),
            if (record.transactionId != null && record.transactionId!.isNotEmpty)
              _detailRow("Transaction ID", record.transactionId!),
            if (record.paidDate != null)
              _detailRow("Paid Date", DateFormat('dd MMM yyyy').format(record.paidDate!)),
            if (record.remarks != null && record.remarks!.isNotEmpty)
              _detailRow("Remarks", record.remarks!),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: GoogleFonts.outfit(color: Colors.grey.shade600, fontSize: 13)),
          Text(value, style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 13)),
        ],
      ),
    );
  }
}
