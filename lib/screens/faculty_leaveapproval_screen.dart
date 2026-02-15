import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:intl/intl.dart';
import '../widgets/skeleton_loader.dart';

class FacultyLeaveApprovalScreen extends StatefulWidget {
  const FacultyLeaveApprovalScreen({super.key});

  @override
  State<FacultyLeaveApprovalScreen> createState() => _FacultyLeaveApprovalScreenState();
}

class _FacultyLeaveApprovalScreenState extends State<FacultyLeaveApprovalScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Pagination
  static const _pageSize = 10;
  String _selectedStatus = 'All';
  final List<String> _statuses = ['All', 'pending', 'approved', 'rejected'];
  final PagingController<DocumentSnapshot?, Map<String, dynamic>> _pagingController =
      PagingController(firstPageKey: null);

  @override
  void initState() {
    super.initState();
    _pagingController.addPageRequestListener((pageKey) {
      _fetchLeaveRequests(pageKey);
    });
  }

  @override
  void dispose() {
    _pagingController.dispose();
    super.dispose();
  }

  Future<void> _fetchLeaveRequests(DocumentSnapshot? pageKey) async {
    final user = _auth.currentUser;
    if (user == null) {
      _pagingController.appendLastPage([]);
      return;
    }

    try {
      final fetchLimit = _pageSize * 3;
      final bool hasStatusFilter = _selectedStatus != 'All';

      debugPrint('📋 [LeaveApproval] _fetchPage called | pageKey: ${pageKey != null ? "cursor" : "null (first page)"} | status=$_selectedStatus');

      List<Map<String, dynamic>> filteredItems = [];
      DocumentSnapshot? currentCursor = pageKey;
      bool isFirestoreExhausted = false;
      int fetchRound = 0;

      while (filteredItems.length < _pageSize && !isFirestoreExhausted) {
        fetchRound++;

        Query query = _db.collection('faculty').doc(user.uid).collection('leave_requests');
        query = query.orderBy('requestedAt', descending: true).limit(fetchLimit);

        if (currentCursor != null) {
          query = query.startAfterDocument(currentCursor);
        }

        final snapshot = await query.get();

        debugPrint('📋 [LeaveApproval] Round $fetchRound: fetched ${snapshot.docs.length} docs (limit=$fetchLimit)');

        if (snapshot.docs.isEmpty) {
          isFirestoreExhausted = true;
          break;
        }

        if (snapshot.docs.length < fetchLimit) {
          isFirestoreExhausted = true;
        }

        currentCursor = snapshot.docs.last;

        for (final doc in snapshot.docs) {
          final data = doc.data() as Map<String, dynamic>;
          data['__docId'] = doc.id; // Stash doc ID for card actions

          // Status filter (case-insensitive)
          if (hasStatusFilter) {
            final status = (data['status'] ?? 'pending').toString().toLowerCase();
            if (status != _selectedStatus.toLowerCase()) continue;
          }

          filteredItems.add(data);
        }

        debugPrint('📋 [LeaveApproval] Round $fetchRound: after filter => ${filteredItems.length} matched | exhausted=$isFirestoreExhausted');

        if (!hasStatusFilter) break;

        if (fetchRound >= 5) {
          isFirestoreExhausted = true;
          break;
        }
      }

      debugPrint('📋 [LeaveApproval] Final: ${filteredItems.length} items | isLastPage=$isFirestoreExhausted');

      if (isFirestoreExhausted) {
        _pagingController.appendLastPage(filteredItems);
      } else {
        final pageItems = filteredItems.length > _pageSize
            ? filteredItems.sublist(0, _pageSize)
            : filteredItems;
        _pagingController.appendPage(pageItems, currentCursor);
      }
    } catch (error) {
      debugPrint('❌ [LeaveApproval] _fetchPage error: $error');
      _pagingController.error = error;
    }
  }

  Future<void> _respondToLeave(BuildContext context, String requestId, String studentId, String status, Map<String, dynamic> data) async {
    final user = _auth.currentUser;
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
        final facultyRef = _db
            .collection("faculty")
            .doc(user.uid)
            .collection("leave_requests")
            .doc(requestId);
            
        final studentRef = _db
            .collection("students")
            .doc(studentId)
            .collection("leave_requests")
            .doc(requestId);

        final batch = _db.batch();

        final updateData = {
          "status": status,
          "response": result,
          "viewed": true,
          "respondedAt": FieldValue.serverTimestamp(),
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

        debugPrint('✅ [LeaveApproval] Leave $requestId updated to $status');

        // Refresh pagination to reflect status change
        _pagingController.refresh();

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
    final user = _auth.currentUser;

    if (user == null) return const Scaffold(body: Center(child: Text("Not logged in")));

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: CustomScrollView(
        slivers: [
          // Premium Gradient Header
          SliverAppBar(
            expandedHeight: 150,
            floating: false,
            pinned: true,
            backgroundColor: const Color(0xFF00695C),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF00695C), Color(0xFF00897B), Color(0xFF26A69A)],
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(56, 20, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          "Leave Requests",
                          style: GoogleFonts.outfit(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Review and manage student leave requests",
                          style: GoogleFonts.outfit(fontSize: 14, color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Status Filter Chips
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: SizedBox(
                height: 36,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _statuses.length,
                  itemBuilder: (context, index) {
                    final status = _statuses[index];
                    final isSelected = _selectedStatus == status;
                    final Color chipColor = status == 'approved'
                        ? Colors.teal
                        : status == 'rejected'
                            ? Colors.redAccent
                            : status == 'pending'
                                ? Colors.amber
                                : const Color(0xFF00695C);
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        selected: isSelected,
                        label: Text(
                          status == 'All' ? 'All' : status[0].toUpperCase() + status.substring(1),
                          style: GoogleFonts.outfit(fontSize: 12),
                        ),
                        selectedColor: chipColor,
                        checkmarkColor: Colors.white,
                        labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.grey.shade700),
                        backgroundColor: Colors.grey.shade100,
                        onSelected: (_) {
                          setState(() => _selectedStatus = status);
                          debugPrint('🔍 [LeaveApproval] Status filter changed: $_selectedStatus');
                          _pagingController.refresh();
                        },
                      ),
                    );
                  },
                ),
              ),
            ),
          ),

          // Paginated Leave List
          PagedSliverList<DocumentSnapshot?, Map<String, dynamic>>(
            pagingController: _pagingController,
            builderDelegate: PagedChildBuilderDelegate<Map<String, dynamic>>(
              itemBuilder: (context, data, index) {
                final docId = data['__docId'] ?? '';
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildLeaveCard(context, docId, data),
                );
              },
              firstPageProgressIndicatorBuilder: (_) => Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: List.generate(5, (_) => const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: SkeletonListTile(),
                  )),
                ),
              ),
              newPageProgressIndicatorBuilder: (_) => const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: CircularProgressIndicator(),
                ),
              ),
              noItemsFoundIndicatorBuilder: (_) => Center(
                child: Padding(
                  padding: const EdgeInsets.only(top: 80),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00695C).withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.event_available_rounded, size: 64, color: const Color(0xFF00695C).withOpacity(0.5)),
                      ),
                      const SizedBox(height: 24),
                      Text("All Caught Up!",
                          style: GoogleFonts.outfit(color: Colors.grey.shade800, fontSize: 20, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text(_selectedStatus == 'All' 
                          ? "No pending leave requests to review."
                          : "No ${_selectedStatus} leave requests found.",
                          style: GoogleFonts.outfit(color: Colors.grey.shade500, fontSize: 14)),
                    ],
                  ),
                ),
              ),
              firstPageErrorIndicatorBuilder: (_) => Center(
                child: Padding(
                  padding: const EdgeInsets.only(top: 80),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline_rounded, size: 64, color: Colors.red.shade300),
                      const SizedBox(height: 16),
                      Text("Error loading requests", style: GoogleFonts.outfit(color: Colors.red.shade700, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () => _pagingController.retryLastFailedRequest(),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text("Retry"),
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00695C)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Bottom padding
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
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
            color: Colors.teal.shade900.withOpacity(0.04),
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
                            colors: [Colors.teal.shade400, Colors.teal.shade700],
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
                                 style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: Colors.teal.shade900)),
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
                              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.teal.shade900),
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
                      style: TextStyle(fontSize: 14, color: Colors.teal.shade900, height: 1.4, fontWeight: FontWeight.w500)),
                  
                  // Faculty Remark if responded
                  if (!isPending && data['response'] != null && data['response'].isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.teal.shade50.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.teal.shade100.withOpacity(0.5)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.rate_review_rounded, size: 14, color: Colors.teal.shade400),
                              const SizedBox(width: 8),
                              Text("YOUR REMARK", style: TextStyle(color: Colors.teal.shade700, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(data['response'], style: TextStyle(fontSize: 13, color: Colors.teal.shade900, fontStyle: FontStyle.italic)),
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
                              backgroundColor: Colors.teal.shade700,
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
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.teal.shade900),
        ),
      ],
    );
  }
}
