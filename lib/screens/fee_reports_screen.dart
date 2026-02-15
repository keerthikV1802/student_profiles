import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:intl/intl.dart';
import '../models/fee_model.dart';
import '../widgets/skeleton_loader.dart';

class FeeReportsScreen extends StatefulWidget {
  final String? restrictedDepartment; // For HOD/Faculty access

  const FeeReportsScreen({super.key, this.restrictedDepartment});

  @override
  State<FeeReportsScreen> createState() => _FeeReportsScreenState();
}

class _FeeReportsScreenState extends State<FeeReportsScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  
  String? _userRole;
  String? _userDept;
  bool _isLoading = true;

  // Filters
  String _selectedDept = 'CSE';  // Default to CSE
  String _selectedStatus = 'All';
  String _selectedScholarship = 'All';
  String _selectedYear = '1';  // Default to Year 1

  final List<String> _departments = ['All', 'CSE', 'ECE', 'EEE', 'MECH', 'CIVIL', 'IT', 'AIDS', 'CSBS'];
  final List<String> _statuses = ['All', 'paid', 'partial', 'pending'];
  final List<String> _years = ['All', '1', '2', '3', '4'];

  static const _pageSize = 5;
  final PagingController<DocumentSnapshot?, Map<String, dynamic>> _pagingController =
      PagingController(firstPageKey: null);

  @override
  void initState() {
    super.initState();
    // Add listener immediately
    _pagingController.addPageRequestListener((pageKey) {
      _fetchPage(pageKey);
    });
    // Load user role, then trigger first page fetch
    _loadUserRole().then((_) {
      _pagingController.refresh();
    });
  }

  @override
  void dispose() {
    _pagingController.dispose();
    super.dispose();
  }

  Future<void> _fetchPage(DocumentSnapshot? pageKey) async {
    try {
      // Use a larger fetch limit to handle sparse in-memory filters
      final fetchLimit = _pageSize * 5;
      final bool hasInMemoryFilters = _selectedYear != 'All' || _selectedScholarship != 'All' || _selectedDept != 'All';
      
      debugPrint('📋 [FeeReports] _fetchPage called | pageKey: ${pageKey != null ? "cursor" : "null (first page)"} | filters: dept=$_selectedDept, status=$_selectedStatus, year=$_selectedYear, scholarship=$_selectedScholarship');
      
      List<Map<String, dynamic>> filteredItems = [];
      DocumentSnapshot? currentCursor = pageKey;
      bool isFirestoreExhausted = false;
      int fetchRound = 0;

      // Re-fetch loop: keep pulling batches until we fill a page or Firestore runs out
      while (filteredItems.length < _pageSize && !isFirestoreExhausted) {
        fetchRound++;
        
        Query query = _db.collectionGroup('fees');

        // Only status at Firestore-level (exact match, case-consistent)
        if (_selectedStatus != 'All') {
          query = query.where('status', isEqualTo: _selectedStatus);
        }

        query = query.orderBy('updatedAt', descending: true).limit(fetchLimit);

        if (currentCursor != null) {
          query = query.startAfterDocument(currentCursor);
        }

        final snapshot = await query.get();
        
        debugPrint('📋 [FeeReports] Round $fetchRound: fetched ${snapshot.docs.length} docs from Firestore (limit=$fetchLimit)');

        if (snapshot.docs.isEmpty) {
          isFirestoreExhausted = true;
          debugPrint('📋 [FeeReports] Round $fetchRound: Firestore exhausted (0 docs returned)');
          break;
        }
        
        // If we got fewer docs than the limit, Firestore has no more
        if (snapshot.docs.length < fetchLimit) {
          isFirestoreExhausted = true;
        }

        // Always advance cursor to the LAST fetched doc (not last matched!)
        currentCursor = snapshot.docs.last;

        // Apply in-memory filters (Department case-insensitive, Year, Scholarship)
        for (final doc in snapshot.docs) {
          final data = doc.data() as Map<String, dynamic>;
          
          // Department filter (case-insensitive)
          if (_selectedDept != 'All') {
            final dept = (data['department'] ?? '').toString().toUpperCase();
            if (dept != _selectedDept.toUpperCase()) continue;
          }

          // Year filter
          if (_selectedYear != 'All') {
            final year = data['year']?.toString() ?? '1';
            if (year != _selectedYear) continue;
          }

          // Scholarship filter
          if (_selectedScholarship != 'All') {
            final recordScholarship = (data['scholarship'] ?? 'none').toString().toLowerCase();
            if (recordScholarship != _selectedScholarship.toLowerCase()) continue;
          }

          filteredItems.add(data);
        }
        
        debugPrint('📋 [FeeReports] Round $fetchRound: after in-memory filter => ${filteredItems.length} total matched items | firestoreExhausted=$isFirestoreExhausted');

        // If no in-memory filters, one round is always enough
        if (!hasInMemoryFilters) break;
        
        // Safety: cap at 5 rounds to prevent runaway fetches
        if (fetchRound >= 5) {
          debugPrint('📋 [FeeReports] Hit max fetch rounds (5), stopping');
          isFirestoreExhausted = true;
          break;
        }
      }

      debugPrint('📋 [FeeReports] Final: ${filteredItems.length} total filtered items | isFirestoreExhausted=$isFirestoreExhausted');

      if (isFirestoreExhausted) {
        // Firestore has no more data — return ALL filtered items (no trimming)
        debugPrint('📋 [FeeReports] → appendLastPage with ${filteredItems.length} items (all data loaded)');
        _pagingController.appendLastPage(filteredItems);
      } else {
        // Firestore has more data — trim to page size, provide cursor for next page
        final pageItems = filteredItems.length > _pageSize 
            ? filteredItems.sublist(0, _pageSize) 
            : filteredItems;
        debugPrint('📋 [FeeReports] → appendPage with ${pageItems.length} items, cursor for next page');
        _pagingController.appendPage(pageItems, currentCursor);
      }
    } catch (error) {
      debugPrint('❌ [FeeReports] _fetchPage error: $error');
      _pagingController.error = error;
    }
  }

  void _refreshPagination() {
    _pagingController.refresh();
  }

  Future<void> _loadUserRole() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    try {
      final userDoc = await _db.collection('users').doc(uid).get();
      if (userDoc.exists) {
        _userRole = userDoc.data()?['role'];
        
        // Get department for HOD/Faculty
        if (_userRole == 'admin') {
          final hodDoc = await _db.collection('hod').doc(uid).get();
          _userDept = hodDoc.data()?['department']?.toString().toUpperCase();
          _selectedDept = _userDept ?? 'All';
        } else if (_userRole == 'faculty') {
          final facultyDoc = await _db.collection('faculty').doc(uid).get();
          _userDept = facultyDoc.data()?['department']?.toString().toUpperCase();
          _selectedDept = _userDept ?? 'All';
        }
      }
    } catch (e) {
      debugPrint("Error loading user role: $e");
    }

    if (mounted) setState(() => _isLoading = false);
  }

  bool get _canChangeDepartment {
    // Only Principal and Payment Editor can view all departments
    return _userRole == 'principal' || _userRole == 'paymenteditor';
  }

  Future<void> _syncOldRecords() async {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("Sync Old Records", style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        content: Text(
          "This will update all fee records with student names and departments. This may take a few minutes.",
          style: GoogleFonts.outfit(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.purple.shade700),
            child: const Text("Sync"),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    // Show progress dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        content: Row(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 20),
            Text("Syncing records...", style: GoogleFonts.outfit()),
          ],
        ),
      ),
    );

    try {
      // Fetch all fee records
      final feesSnapshot = await _db.collectionGroup('fees').get();
      int updatedCount = 0;

      for (var feeDoc in feesSnapshot.docs) {
        final feeData = feeDoc.data() as Map<String, dynamic>;
        final studentId = feeData['studentId'];

        // Check if record needs updating (missing studentName OR updatedAt)
        final needsUpdate = (feeData['studentName'] == null || feeData['studentName'] == 'Unknown') ||
                           (feeData['updatedAt'] == null);
        
        if (!needsUpdate) continue;
        if (studentId == null) continue;

        // Fetch student data
        final studentDoc = await _db.collection('students').doc(studentId).get();
        if (!studentDoc.exists) continue;

        final studentData = studentDoc.data() ?? {};
        final studentName = studentData['name'] ?? 'Unknown';
        final registerNo = studentData['registerNo'] ?? 'Unknown';
        final department = (studentData['department'] ?? 'General').toString().toUpperCase();

        // Update fee record with denormalized data AND updatedAt
        await feeDoc.reference.update({
          'studentName': studentName,
          'registerNo': registerNo,
          'department': department,
          'dept': department,
          'updatedAt': FieldValue.serverTimestamp(), // Add this for pagination!
        });

        updatedCount++;
      }

      if (mounted) Navigator.pop(context); // Close progress dialog

      // Show success
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("✅ Synced $updatedCount records!", style: GoogleFonts.outfit()),
            backgroundColor: Colors.green.shade700,
          ),
        );
        _refreshPagination();
      }
    } catch (e) {
      if (mounted) Navigator.pop(context); // Close progress dialog
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error syncing: $e", style: GoogleFonts.outfit()),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text("Fee Reports", style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.purple.shade900,
        elevation: 0,
        actions: [
          // Sync button to update old records
          if (_userRole == 'principal' || _userRole == 'paymenteditor')
            IconButton(
              icon: const Icon(Icons.sync_rounded),
              tooltip: "Sync old records",
              onPressed: _syncOldRecords,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Filters Section
                _buildFiltersSection(),
                
                // Summary Stats
                _buildSummaryStats(),
                
                // Reports List
                Expanded(child: _buildReportsList()),
              ],
            ),
    );
  }

  Widget _buildFiltersSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Department and Status Row
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Department", style: GoogleFonts.outfit(fontSize: 11, color: Colors.grey.shade600, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedDept,
                          isExpanded: true,
                          style: GoogleFonts.outfit(fontSize: 13, color: Colors.black87),
                          items: (_canChangeDepartment ? _departments : [_userDept ?? 'All'])
                              .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                              .toList(),
                          onChanged: _canChangeDepartment ? (val) {
                            setState(() => _selectedDept = val!);
                            _refreshPagination();
                          } : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Status", style: GoogleFonts.outfit(fontSize: 11, color: Colors.grey.shade600, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedStatus,
                          isExpanded: true,
                          style: GoogleFonts.outfit(fontSize: 13, color: Colors.black87),
                          items: _statuses.map((s) => DropdownMenuItem(
                            value: s,
                            child: Text(s == 'All' ? 'All Status' : FeeRecord.getStatusLabel(s)),
                          )).toList(),
                          onChanged: (val) {
                            setState(() => _selectedStatus = val!);
                            _refreshPagination();
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Scholarship and Year Row
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Scholarship", style: GoogleFonts.outfit(fontSize: 11, color: Colors.grey.shade600, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedScholarship,
                          isExpanded: true,
                          style: GoogleFonts.outfit(fontSize: 13, color: Colors.black87),
                          items: ['All', ...FeeRecord.scholarshipTypes].map((s) => DropdownMenuItem(
                            value: s,
                            child: Text(s == 'All' ? 'All Types' : FeeRecord.getScholarshipLabel(s), overflow: TextOverflow.ellipsis),
                          )).toList(),
                          onChanged: (val) {
                            setState(() => _selectedScholarship = val!);
                            _refreshPagination();
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Year", style: GoogleFonts.outfit(fontSize: 11, color: Colors.grey.shade600, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedYear,
                          isExpanded: true,
                          style: GoogleFonts.outfit(fontSize: 13, color: Colors.black87),
                          items: _years.map((y) => DropdownMenuItem(
                            value: y,
                            child: Text(y == 'All' ? 'All Years' : '${y}${_getYearSuffix(y)} Year'),
                          )).toList(),
                          onChanged: (val) {
                            setState(() => _selectedYear = val!);
                            _refreshPagination();
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _getYearSuffix(String year) {
    switch (year) {
      case '1': return 'st';
      case '2': return 'nd';
      case '3': return 'rd';
      default: return 'th';
    }
  }

  Widget _buildSummaryStats() {
    Query query = _db.collectionGroup('fees');
    
    // Apply filters to stats query where possible
    if (_selectedDept != 'All') {
      query = query.where('department', isEqualTo: _selectedDept);
    }
    if (_selectedStatus != 'All') {
      query = query.where('status', isEqualTo: _selectedStatus);
    }

    return StreamBuilder<QuerySnapshot>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(20)),
            child: Text("Error loading stats: ${snapshot.error}", style: GoogleFonts.outfit(color: Colors.red.shade700, fontSize: 12)),
          );
        }

        int totalRecords = 0;
        double totalCollected = 0;
        double totalPending = 0;
        double totalScholarship = 0;

        if (snapshot.hasData) {
          for (var doc in snapshot.data!.docs) {
            final data = doc.data() as Map<String, dynamic>;
            
            // Year filter (direct 'year' field or fallback to semester)
            if (_selectedYear != 'All') {
              final recordYear = (data['year'] ?? data['semester'] ?? 1).toString();
              if (recordYear != _selectedYear) continue;
            }

            // Scholarship filter
            if (_selectedScholarship != 'All') {
              final recordScholarship = (data['scholarship'] ?? 'none').toString().toLowerCase();
              final filterScholarship = _selectedScholarship.toLowerCase();
              if (recordScholarship != filterScholarship) continue;
            }
            
            totalRecords++;
            totalCollected += (data['paidAmount'] ?? 0).toDouble();
            totalPending += (data['pendingAmount'] ?? 0).toDouble();
            totalScholarship += (data['scholarshipAmount'] ?? 0).toDouble();
          }
        }

        return Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.purple.shade700, Colors.purple.shade500],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(child: _summaryTile("Records", totalRecords.toString(), Icons.receipt_long_rounded)),
                  Expanded(child: _summaryTile("Collected", "₹${_formatAmount(totalCollected)}", Icons.check_circle_rounded)),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _summaryTile("Pending", "₹${_formatAmount(totalPending)}", Icons.pending_rounded)),
                  Expanded(child: _summaryTile("Scholarship", "₹${_formatAmount(totalScholarship)}", Icons.school_rounded)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _summaryTile(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white70, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: GoogleFonts.outfit(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                Text(label, style: GoogleFonts.outfit(color: Colors.white70, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportsList() {
    return PagedListView<DocumentSnapshot?, Map<String, dynamic>>(
      pagingController: _pagingController,
      padding: const EdgeInsets.all(16),
      builderDelegate: PagedChildBuilderDelegate<Map<String, dynamic>>(
        itemBuilder: (context, data, index) => _buildReportCard(data),
        firstPageProgressIndicatorBuilder: (_) => Padding(
          padding: EdgeInsets.zero,
          child: Column(
            children: List.generate(5, (index) => const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: SkeletonCard(),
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
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.analytics_outlined, size: 64, color: Colors.grey.shade300),
              const SizedBox(height: 16),
              Text("No fee records found", style: GoogleFonts.outfit(color: Colors.grey.shade500)),
            ],
          ),
        ),
        firstPageErrorIndicatorBuilder: (context) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline_rounded, size: 64, color: Colors.red.shade300),
                const SizedBox(height: 16),
                Text("Error loading fees", style: GoogleFonts.outfit(color: Colors.red.shade700, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(
                  _pagingController.error.toString(),
                  style: GoogleFonts.outfit(color: Colors.grey.shade600, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => _pagingController.retryLastFailedRequest(),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text("Retry"),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.purple.shade700),
                ),
              ],
            ),
          ),
        ),
        newPageErrorIndicatorBuilder: (context) => Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: IconButton(
              icon: const Icon(Icons.refresh_rounded, color: Colors.red),
              onPressed: () => _pagingController.retryLastFailedRequest(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReportCard(Map<String, dynamic> data) {
    final status = data['status'] ?? 'pending';
    final paidAmount = (data['paidAmount'] ?? 0).toDouble();
    final pendingAmount = (data['pendingAmount'] ?? 0).toDouble();
    final scholarship = data['scholarship'] ?? 'none';
    final academicYear = data['academicYear'] ?? '';
    final semester = data['semester'] ?? 1;

    // Denormalized fields
    final studentName = data['studentName'] ?? 'Unknown';
    final registerNo = data['registerNo'] ?? 'No Reg No';
    final department = (data['department'] ?? 'General').toString().toUpperCase();

    Color statusColor;
    switch (status) {
      case 'paid':
        statusColor = Colors.green;
        break;
      case 'partial':
        statusColor = Colors.orange;
        break;
      default:
        statusColor = Colors.red;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              studentName.isNotEmpty ? studentName[0].toUpperCase() : "?",
              style: GoogleFonts.outfit(color: statusColor, fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ),
        ),
        title: Text(studentName, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14), overflow: TextOverflow.ellipsis),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("$registerNo • $department", style: GoogleFonts.outfit(color: Colors.grey.shade600, fontSize: 12), overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Text("$academicYear Sem $semester${scholarship.toLowerCase() != 'none' ? ' • ${FeeRecord.getScholarshipLabel(scholarship)}' : ''}", 
              style: GoogleFonts.outfit(color: Colors.blue.shade600, fontSize: 11),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        trailing: SizedBox(
          width: 80,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                "₹${_formatAmount(paidAmount)}",
                style: GoogleFonts.outfit(color: Colors.green.shade700, fontWeight: FontWeight.bold, fontSize: 13),
              ),
              Text(
                "₹${_formatAmount(pendingAmount)} due",
                style: GoogleFonts.outfit(color: Colors.red.shade400, fontSize: 10),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: GoogleFonts.outfit(fontSize: 10, color: color, fontWeight: FontWeight.w600),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  String _formatAmount(double amount) {
    if (amount >= 100000) {
      return "${(amount / 100000).toStringAsFixed(1)}L";
    } else if (amount >= 1000) {
      return "${(amount / 1000).toStringAsFixed(1)}K";
    }
    return NumberFormat('#,##,###').format(amount);
  }
}
