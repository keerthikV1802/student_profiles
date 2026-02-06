import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../widgets/skeleton_loader.dart';

class AdministrativeLeavesScreen extends StatefulWidget {
  final String? restrictedDepartment; // If non-null, only show this department (for HODs)

  const AdministrativeLeavesScreen({super.key, this.restrictedDepartment});

  @override
  State<AdministrativeLeavesScreen> createState() => _AdministrativeLeavesScreenState();
}

class _AdministrativeLeavesScreenState extends State<AdministrativeLeavesScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text("Approved Leave History", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.indigo.shade900,
        elevation: 0,
      ),
      body: Column(
        children: [
          _buildInfoBanner(),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _getLeavesStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return ListView.builder(
                    itemCount: 8,
                    itemBuilder: (_, __) => const SkeletonListTile(),
                  );
                }
                
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return _buildEmptyState();
                }

                // Filter to only include documents from the student sub-collection path
                // to avoid duplicates from the faculty's mirrored leave_requests.
                final leavesDocs = snapshot.data!.docs.where((doc) {
                  return doc.reference.path.contains('students/');
                }).toList();

                if (leavesDocs.isEmpty) {
                  return _buildEmptyState();
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: leavesDocs.length,
                  itemBuilder: (context, index) {
                    final data = leavesDocs[index].data() as Map<String, dynamic>;
                    return _buildLeaveRecordCard(data);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Stream<QuerySnapshot> _getLeavesStream() {
    // Use collectionGroup to find all "leave_requests" sub-collections
    Query query = _db.collectionGroup("leave_requests")
        .where("status", isEqualTo: "approved");
    
    // Filter by department if restricted (for HODs)
    if (widget.restrictedDepartment != null) {
      query = query.where("department", isEqualTo: widget.restrictedDepartment!.toLowerCase());
    }
    
    // Order by respondedAt (or requestedAt if respondedAt is missing in older docs)
    // Note: Creating a composite index for this collection group query may be required in Firebase
    return query.orderBy("requestedAt", descending: true).snapshots();
  }

  Widget _buildInfoBanner() {
    return Container(
      width: double.infinity,
      color: Colors.indigo.shade50,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Text(
        widget.restrictedDepartment != null 
            ? "Displaying approved leaves for ${widget.restrictedDepartment} department."
            : "Aggregated view of all approved student leaves across institution.",
        style: TextStyle(color: Colors.indigo.shade700, fontSize: 13, fontWeight: FontWeight.w500),
      ),
    );
  }

  Widget _buildLeaveRecordCard(Map<String, dynamic> data) {
    final fromDate = (data['fromDate'] as Timestamp?)?.toDate();
    final toDate = (data['toDate'] as Timestamp?)?.toDate();
    final approvedAt = (data['respondedAt'] as Timestamp?)?.toDate() ?? (data['requestedAt'] as Timestamp?)?.toDate();

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.indigo.shade100,
                  child: Text(
                    data['studentName']?[0].toUpperCase() ?? "?",
                    style: TextStyle(color: Colors.indigo.shade700, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(data['studentName'] ?? "Unknown Student",
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text("${data['registerNo'] ?? 'No Reg No'} • ${data['department'] ?? 'General'}",
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                _buildIconDetail(Icons.calendar_today_rounded, 
                    "${fromDate != null ? DateFormat('MMM d, yyyy').format(fromDate) : '??'} - ${toDate != null ? DateFormat('MMM d, yyyy').format(toDate) : '??'}"),
                const Spacer(),
                const Icon(Icons.timer_outlined, size: 14, color: Colors.indigo),
                const SizedBox(width: 4),
                Text(
                  "${fromDate != null && toDate != null ? toDate.difference(fromDate).inDays + 1 : 0} Days",
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text("Reason for Leave:", style: TextStyle(color: Colors.grey.shade500, fontSize: 12, fontWeight: FontWeight.bold)),
            Text(data['reason'] ?? "N/A", style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.green.shade100),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.verified_user_rounded, color: Colors.green.shade700, size: 14),
                      const SizedBox(width: 4),
                      Text("Approved by ${data['facultyName'] ?? 'Faculty'}", 
                          style: TextStyle(color: Colors.green.shade900, fontSize: 12, fontWeight: FontWeight.bold)),
                      const Spacer(),
                      Text(
                        approvedAt != null ? DateFormat('MMM d').format(approvedAt) : "",
                        style: TextStyle(color: Colors.green.shade700, fontSize: 11),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Remark: ${data['response'] ?? 'No remark'}",
                    style: TextStyle(color: Colors.green.shade800, fontSize: 12, fontStyle: FontStyle.italic),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIconDetail(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.indigo),
        const SizedBox(width: 8),
        Text(text, style: const TextStyle(fontSize: 13)),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history_toggle_off_rounded, size: 80, color: Colors.grey.shade200),
          const SizedBox(height: 16),
          Text("No approved leaves found", style: TextStyle(color: Colors.grey.shade400, fontSize: 16)),
        ],
      ),
    );
  }
}
