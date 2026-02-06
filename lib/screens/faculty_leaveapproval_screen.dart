import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../widgets/skeleton_loader.dart';

class FacultyLeaveApprovalScreen extends StatelessWidget {
  const FacultyLeaveApprovalScreen({super.key});

  Future<void> _respondToLeave(BuildContext context, String requestId, String studentId, String status, Map<String, dynamic> data) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final TextEditingController responseController = TextEditingController();

    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        final isApprove = status == "approved";
        final accentColor = isApprove ? Colors.teal : Colors.redAccent;
        
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header Icon
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: accentColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isApprove ? Icons.check_circle_rounded : Icons.report_problem_rounded,
                    color: accentColor,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 20),
                
                // Title
                Text(
                  isApprove ? "Approve Request" : "Reject Request",
                  style: TextStyle(
                    fontSize: 20, 
                    fontWeight: FontWeight.w800, 
                    color: Colors.indigo.shade900
                  ),
                ),
                const SizedBox(height: 12),
                
                // Subtitle
                Text(
                  isApprove 
                    ? "Add a message for the student regarding their leave approval."
                    : "Please provide a reason for rejecting this leave request.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 24),
                
                // Input
                TextField(
                  controller: responseController,
                  maxLines: 3,
                  autofocus: true,
                  style: const TextStyle(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: isApprove ? "Extra remarks (optional)..." : "Reason for rejection...",
                    hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: Colors.grey.shade200),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: Colors.grey.shade100),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: accentColor.withOpacity(0.5), width: 2),
                    ),
                    contentPadding: const EdgeInsets.all(16),
                  ),
                ),
                const SizedBox(height: 24),
                
                // Buttons
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: Text("Cancel", style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context, responseController.text.isEmpty ? "No remarks" : responseController.text),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accentColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 0,
                        ),
                        child: Text(isApprove ? "Confirm" : "Reject", style: const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    if (result != null) {
      try {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Updating status..."), duration: Duration(seconds: 1)));
        }

        // 1. Prepare references
        final facultyRef = FirebaseFirestore.instance
            .collection("faculty")
            .doc(user.uid)
            .collection("leave_requests")
            .doc(requestId);
            
        final studentRef = FirebaseFirestore.instance
            .collection("students")
            .doc(studentId)
            .collection("leave_requests")
            .doc(requestId);

        final batch = FirebaseFirestore.instance.batch();

        final updateData = {
          "status": status,
          "response": result,
          "viewed": true,
          "respondedAt": FieldValue.serverTimestamp(),
          // include department if missing in the doc to fix existing history issues
          if (data['department'] != null) "department": data['department'],
        };

        // 2. Perform atomic batch update
        batch.update(facultyRef, updateData);
        batch.update(studentRef, {
          "status": status,
          "response": result,
          "respondedAt": FieldValue.serverTimestamp(),
          if (data['department'] != null) "department": data['department'],
        });

        await batch.commit();

        // Note: The global "approved_leaves" write is removed in favor of Collection Group Queries.
        // This batch ensures the history is synchronized in both locations.


        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Status updated to $status"), backgroundColor: status == "approved" ? Colors.green : Colors.red),
          );
        }
      } catch (e) {
        debugPrint("❌ Error updating leave: $e");
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Failed to update status: $e"), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return const Scaffold(body: Center(child: Text("Not logged in")));

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text("Leave Requests", style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.5)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.indigo.shade900,
        elevation: 0,
        centerTitle: false,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            child: CircleAvatar(
              backgroundColor: Colors.indigo.shade50,
              radius: 18,
              child: Icon(Icons.history_toggle_off_rounded, color: Colors.indigo.shade700, size: 20),
            ),
          )
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("faculty")
            .doc(user.uid)
            .collection("leave_requests")
            .orderBy("requestedAt", descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: 5,
              itemBuilder: (_, __) => const SkeletonListTile(),
            );
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.indigo.shade50,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.auto_awesome_motion_rounded, size: 64, color: Colors.indigo.shade200),
                  ),
                  const SizedBox(height: 24),
                  Text("All Caught Up!", 
                      style: TextStyle(color: Colors.indigo.shade900, fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text("No pending leave requests to review.", 
                      style: TextStyle(color: Colors.grey.shade500, fontSize: 14)),
                ],
              ),
            );
          }

          final requests = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              final req = requests[index];
              final data = req.data() as Map<String, dynamic>;
              return _buildLeaveCard(context, req.id, data);
            },
          );
        },
      ),
    );
  }

  Widget _buildLeaveCard(BuildContext context, String reqId, Map<String, dynamic> data) {
    final bool isPending = data['status'] == 'pending';
    final Color statusColor = data['status'] == "approved" 
        ? Colors.teal 
        : data['status'] == "rejected" ? Colors.redAccent : Colors.amber;
    
    final fromDate = (data['fromDate'] as Timestamp?)?.toDate();
    final toDate = (data['toDate'] as Timestamp?)?.toDate();
    final requestedAt = (data['requestedAt'] as Timestamp?)?.toDate();

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.indigo.shade900.withOpacity(0.04),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Column(
          children: [
            // Status Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              color: statusColor.withOpacity(0.05),
              child: Row(
                children: [
                  Icon(
                    isPending ? Icons.hourglass_empty_rounded : (data['status'] == "approved" ? Icons.check_circle_rounded : Icons.cancel_rounded),
                    size: 14,
                    color: statusColor,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    data['status'].toString().toUpperCase(),
                    style: TextStyle(color: statusColor, fontWeight: FontWeight.w800, fontSize: 11, letterSpacing: 0.5),
                  ),
                  const Spacer(),
                  if (requestedAt != null)
                    Text(
                      DateFormat('MMM d, hh:mm a').format(requestedAt),
                      style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
                    ),
                ],
              ),
            ),
            
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Student Header
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.indigo.shade400, Colors.indigo.shade700],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Center(
                          child: Text(
                            data['studentName']?[0].toUpperCase() ?? "?",
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(data['studentName'] ?? "Unknown", 
                                 style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: Colors.indigo.shade900)),
                            Text("${data['registerNo'] ?? 'Reg ID N/A'} • ${data['department'] ?? 'Dept N/A'}", 
                                 style: TextStyle(color: Colors.grey.shade600, fontSize: 13, fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 20),
                  
                  // Date and Duration
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade100),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildDateInfo("FROM", fromDate),
                        Container(height: 30, width: 1, color: Colors.grey.shade200),
                        _buildDateInfo("TO", toDate),
                        Container(height: 30, width: 1, color: Colors.grey.shade200),
                        Column(
                          children: [
                            Text("DAYS", style: TextStyle(color: Colors.grey.shade500, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
                            const SizedBox(height: 4),
                            Text(
                              fromDate != null && toDate != null ? "${toDate.difference(fromDate).inDays + 1}" : "0",
                              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.indigo.shade900),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 20),
                  
                  // Reason section
                  Text("LEAVE REASON", 
                      style: TextStyle(color: Colors.grey.shade500, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
                  const SizedBox(height: 8),
                  Text(data['reason'] ?? "No reason provided", 
                      style: TextStyle(fontSize: 14, color: Colors.indigo.shade900, height: 1.4, fontWeight: FontWeight.w500)),
                  
                  // Faculty Remark if responded
                  if (!isPending && data['response'] != null && data['response'].isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.indigo.shade50.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.indigo.shade100.withOpacity(0.5)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.rate_review_rounded, size: 14, color: Colors.indigo.shade400),
                              const SizedBox(width: 8),
                              Text("YOUR REMARK", style: TextStyle(color: Colors.indigo.shade700, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(data['response'], style: TextStyle(fontSize: 13, color: Colors.indigo.shade900, fontStyle: FontStyle.italic)),
                        ],
                      ),
                    ),
                  ],
                  
                  // Actions
                  if (isPending) ...[
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () => _respondToLeave(context, reqId, data['studentId'], "rejected", data),
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.redAccent,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                            child: const Text("Reject", style: TextStyle(fontWeight: FontWeight.w800)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => _respondToLeave(context, reqId, data['studentId'], "approved", data),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.indigo.shade700,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              elevation: 0,
                            ),
                            child: const Text("Approve", style: TextStyle(fontWeight: FontWeight.w800)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateInfo(String label, DateTime? date) {
    return Column(
      children: [
        Text(label, style: TextStyle(color: Colors.grey.shade500, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
        const SizedBox(height: 4),
        Text(
          date != null ? DateFormat('MMM d').format(date) : "??",
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.indigo.shade900),
        ),
      ],
    );
  }
}
