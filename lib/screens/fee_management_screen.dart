import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:intl/intl.dart';
import '../models/fee_model.dart';
import '../widgets/skeleton_loader.dart';
import 'student/fees_screen.dart';

class FeeManagementScreen extends StatefulWidget {
  const FeeManagementScreen({super.key});

  @override
  State<FeeManagementScreen> createState() => _FeeManagementScreenState();
}

class _FeeManagementScreenState extends State<FeeManagementScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedDept = 'All';
  final List<String> _departments = ['All', 'CSE', 'ECE', 'EEE', 'MECH', 'CIVIL', 'IT', 'AIDS', 'CSBS'];
  Map<String, double> _scholarshipAmounts = {};
  Timer? _searchDebounce;

  static const _pageSize = 10;
  final PagingController<DocumentSnapshot?, Map<String, dynamic>> _pagingController =
      PagingController(firstPageKey: null);

  @override
  void initState() {
    super.initState();
    _pagingController.addPageRequestListener((pageKey) {
      _fetchPage(pageKey);
    });
    _loadScholarshipAmounts();
  }

  @override
  void dispose() {
    _pagingController.dispose();
    _searchController.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      setState(() => _searchQuery = query.toLowerCase());
      debugPrint('🔍 [FeeMgmt] Search changed: "$_searchQuery" → refreshing pagination');
      _pagingController.refresh();
    });
  }

  void _onDeptChanged(String dept) {
    setState(() => _selectedDept = dept);
    debugPrint('🔍 [FeeMgmt] Department changed: $_selectedDept → refreshing pagination');
    _pagingController.refresh();
  }

  Future<void> _fetchPage(DocumentSnapshot? pageKey) async {
    try {
      final fetchLimit = _pageSize * 3; // 30 docs per Firestore batch
      final bool hasSearchFilter = _searchQuery.isNotEmpty;
      final bool hasDeptFilter = _selectedDept != 'All';
      final bool hasInMemoryFilters = hasSearchFilter || hasDeptFilter;

      debugPrint('📋 [FeeMgmt] _fetchPage called | pageKey: ${pageKey != null ? "cursor" : "null (first page)"} | dept=$_selectedDept, search="$_searchQuery"');

      List<Map<String, dynamic>> filteredItems = [];
      DocumentSnapshot? currentCursor = pageKey;
      bool isFirestoreExhausted = false;
      int fetchRound = 0;

      // Re-fetch loop: keep pulling batches until we have enough items or Firestore is exhausted
      while (filteredItems.length < _pageSize && !isFirestoreExhausted) {
        fetchRound++;

        Query query = _db.collection('students');

        // No Firestore-level dept filter — done in-memory for case-insensitive matching
        query = query.orderBy('name').limit(fetchLimit);

        if (currentCursor != null) {
          query = query.startAfterDocument(currentCursor);
        }

        final snapshot = await query.get();

        debugPrint('📋 [FeeMgmt] Round $fetchRound: fetched ${snapshot.docs.length} docs from Firestore (limit=$fetchLimit)');

        if (snapshot.docs.isEmpty) {
          isFirestoreExhausted = true;
          debugPrint('📋 [FeeMgmt] Round $fetchRound: Firestore exhausted (0 docs)');
          break;
        }

        if (snapshot.docs.length < fetchLimit) {
          isFirestoreExhausted = true;
        }

        // Always advance cursor to last fetched doc
        currentCursor = snapshot.docs.last;

        // Apply in-memory filters (department + search) — case-insensitive
        for (final doc in snapshot.docs) {
          final data = doc.data() as Map<String, dynamic>;
          data['__docId'] = doc.id; // Stash doc ID for later use

          // Department filter (case-insensitive: matches 'cse', 'CSE', 'Cse', etc.)
          if (hasDeptFilter) {
            final dept = (data['department'] ?? '').toString().toUpperCase();
            if (dept != _selectedDept.toUpperCase()) continue;
          }

          // Search filter
          if (hasSearchFilter) {
            final name = (data['name'] ?? '').toString().toLowerCase();
            final regNo = (data['registerNo'] ?? '').toString().toLowerCase();
            if (!name.contains(_searchQuery) && !regNo.contains(_searchQuery)) continue;
          }

          filteredItems.add(data);
        }

        debugPrint('📋 [FeeMgmt] Round $fetchRound: after in-memory filter => ${filteredItems.length} total matched | firestoreExhausted=$isFirestoreExhausted');

        // If no in-memory filters, one round is enough
        if (!hasInMemoryFilters) break;

        // Safety cap
        if (fetchRound >= 5) {
          debugPrint('📋 [FeeMgmt] Hit max fetch rounds (5), stopping');
          isFirestoreExhausted = true;
          break;
        }
      }

      debugPrint('📋 [FeeMgmt] Final: ${filteredItems.length} total filtered items | isFirestoreExhausted=$isFirestoreExhausted');

      if (isFirestoreExhausted) {
        debugPrint('📋 [FeeMgmt] → appendLastPage with ${filteredItems.length} items (all data loaded)');
        _pagingController.appendLastPage(filteredItems);
      } else {
        final pageItems = filteredItems.length > _pageSize
            ? filteredItems.sublist(0, _pageSize)
            : filteredItems;
        debugPrint('📋 [FeeMgmt] → appendPage with ${pageItems.length} items, cursor for next page');
        _pagingController.appendPage(pageItems, currentCursor);
      }
    } catch (error) {
      debugPrint('❌ [FeeMgmt] _fetchPage error: $error');
      _pagingController.error = error;
    }
  }

  Future<void> _loadScholarshipAmounts() async {
    try {
      final doc = await _db.collection('settings').doc('scholarship_amounts').get();
      if (doc.exists && mounted) {
        setState(() {
          _scholarshipAmounts = Map<String, double>.from(
            (doc.data() ?? {}).map((k, v) => MapEntry(k, (v ?? 0).toDouble())),
          );
        });
      }
    } catch (e) {
      debugPrint("Error loading scholarship amounts: $e");
    }
  }

  String _getFirestoreKey(String scholarshipType) {
    return scholarshipType.toLowerCase()
        .replaceAll(' ', '_')
        .replaceAll('.', '_')
        .replaceAll('(', '')
        .replaceAll(')', '')
        .replaceAll('%', 'pct');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text("Fee Management", style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0D47A1),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Search and Filter Section
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: Column(
              children: [
                // Search Bar
                TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    hintText: "Search by name or register number...",
                    hintStyle: GoogleFonts.outfit(color: Colors.grey.shade400),
                    prefixIcon: const Icon(Icons.search_rounded, color: Colors.grey),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, color: Colors.grey),
                            onPressed: () {
                              _searchController.clear();
                              _onSearchChanged('');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.grey.shade100,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                ),
                const SizedBox(height: 12),
                // Department Filter
                SizedBox(
                  height: 36,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _departments.length,
                    itemBuilder: (context, index) {
                      final dept = _departments[index];
                      final isSelected = _selectedDept == dept;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          selected: isSelected,
                          label: Text(dept, style: GoogleFonts.outfit(fontSize: 12)),
                          selectedColor: const Color(0xFF0D47A1),
                          checkmarkColor: Colors.white,
                          labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.grey.shade700),
                          backgroundColor: Colors.grey.shade100,
                          onSelected: (_) => _onDeptChanged(dept),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          // Students List (Paginated)
          Expanded(
            child: PagedListView<DocumentSnapshot?, Map<String, dynamic>>(
              pagingController: _pagingController,
              padding: const EdgeInsets.all(16),
              builderDelegate: PagedChildBuilderDelegate<Map<String, dynamic>>(
                itemBuilder: (context, data, index) {
                  final docId = data['__docId'] ?? '';
                  return _buildStudentCard(docId, data);
                },
                firstPageProgressIndicatorBuilder: (_) => Column(
                  children: List.generate(8, (_) => const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: SkeletonCard(),
                  )),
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
                      Icon(Icons.search_off_rounded, size: 64, color: Colors.grey.shade300),
                      const SizedBox(height: 16),
                      Text("No matching students", style: GoogleFonts.outfit(color: Colors.grey.shade500)),
                    ],
                  ),
                ),
                firstPageErrorIndicatorBuilder: (context) => Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline_rounded, size: 64, color: Colors.red.shade300),
                      const SizedBox(height: 16),
                      Text("Error loading students", style: GoogleFonts.outfit(color: Colors.red.shade700, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text(_pagingController.error.toString(), style: GoogleFonts.outfit(color: Colors.grey.shade600, fontSize: 12), textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () => _pagingController.retryLastFailedRequest(),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text("Retry"),
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0D47A1)),
                      ),
                    ],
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
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentCard(String studentId, Map<String, dynamic> data) {
    final name = data['name'] ?? 'Unknown';
    final regNo = data['registerNo'] ?? 'No Reg No';
    final dept = data['department'] ?? 'General';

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
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: const Color(0xFF0D47A1).withOpacity(0.1),
          child: Text(
            name[0].toUpperCase(),
            style: GoogleFonts.outfit(color: const Color(0xFF0D47A1), fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(name, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 15)),
        subtitle: Text("$regNo • $dept", style: GoogleFonts.outfit(color: Colors.grey.shade600, fontSize: 12)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // View Fees Button
            IconButton(
              icon: Icon(Icons.visibility_rounded, color: Colors.blue.shade400),
              tooltip: "View Fees",
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => FeesScreen(studentId: studentId, isViewOnly: true)),
              ),
            ),
            // Add/Update Fee Button
            IconButton(
              icon: Icon(Icons.add_circle_rounded, color: Colors.green.shade500),
              tooltip: "Add/Update Fee",
              onPressed: () => _showAddFeeDialog(studentId, name, regNo, data['scholarship'] ?? 'None'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddFeeDialog(String studentId, String studentName, String registerNo, String studentScholarship) {
    // Validate scholarship from student profile
    final isValidScholarship = studentScholarship.isNotEmpty && 
        studentScholarship.toLowerCase() != 'none' && 
        FeeRecord.scholarshipTypes.contains(studentScholarship);
    
    // If no valid scholarship, show dialog to update student profile
    if (!isValidScholarship && studentScholarship.toLowerCase() != 'none') {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text("Scholarship Not Set", style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
          content: Text(
            "This student doesn't have a scholarship type set in their profile. Please update the student's profile first to set their scholarship type.",
            style: GoogleFonts.outfit(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("OK"),
            ),
          ],
        ),
      );
      return;
    }
    
    final formKey = GlobalKey<FormState>();
    String academicYear = '2024-25';
    int semester = 1;
    double totalFee = 0;
    double paidAmount = 0;
    
    // Use scholarship from student's profile (read-only)
    String scholarship = FeeRecord.scholarshipTypes.contains(studentScholarship) 
        ? studentScholarship 
        : 'None';
    
    // Auto-fill scholarship amount from settings
    double scholarshipAmount = _scholarshipAmounts[_getFirestoreKey(scholarship)] ?? 0;
    
    String paymentMode = 'cash';
    String? transactionId;
    String? remarks;
    
    // Controller for scholarship amount to update dynamically
    final scholarshipAmountController = TextEditingController(
      text: scholarshipAmount > 0 ? scholarshipAmount.toString() : '',
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          height: MediaQuery.of(context).size.height * 0.85,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF0D47A1),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Add Fee Record", style: GoogleFonts.outfit(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                          Text(studentName, style: GoogleFonts.outfit(color: Colors.white70, fontSize: 13)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),

              // Form
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Academic Year
                        _buildLabel("Academic Year"),
                        DropdownButtonFormField<String>(
                          value: academicYear,
                          decoration: _inputDecoration(),
                          items: ['2023-24', '2024-25', '2025-26'].map((y) => DropdownMenuItem(value: y, child: Text(y))).toList(),
                          onChanged: (val) => academicYear = val!,
                        ),
                        const SizedBox(height: 16),

                        // Year of Study
                        _buildLabel("Year of Study"),
                        DropdownButtonFormField<int>(
                          value: semester,
                          decoration: _inputDecoration(),
                          items: [1, 2, 3, 4].map((y) => DropdownMenuItem(value: y, child: Text("Year $y"))).toList(),
                          onChanged: (val) => semester = val!,
                        ),
                        const SizedBox(height: 16),

                        // Total Fee
                        _buildLabel("Total Fee (₹)"),
                        TextFormField(
                          keyboardType: TextInputType.number,
                          decoration: _inputDecoration(hint: "Enter total fee amount"),
                          validator: (val) => (double.tryParse(val ?? '') ?? 0) <= 0 ? "Enter valid amount" : null,
                          onChanged: (val) => totalFee = double.tryParse(val) ?? 0,
                        ),
                        const SizedBox(height: 16),

                        // Scholarship (Read-only - from student profile)
                        _buildLabel("Scholarship Type (from student profile)"),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                scholarship.toLowerCase() != 'none' 
                                    ? Icons.school_rounded 
                                    : Icons.remove_circle_outline_rounded,
                                color: scholarship.toLowerCase() != 'none' 
                                    ? Colors.green.shade600 
                                    : Colors.grey.shade500,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  FeeRecord.getScholarshipLabel(scholarship),
                                  style: GoogleFonts.outfit(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                              Icon(Icons.lock_rounded, color: Colors.grey.shade400, size: 16),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Scholarship Amount
                        if (scholarship.toLowerCase() != 'none') ...[
                          _buildLabel("Scholarship Amount (₹) - auto-filled from settings"),
                          TextFormField(
                            controller: scholarshipAmountController,
                            keyboardType: TextInputType.number,
                            decoration: _inputDecoration(hint: "Enter scholarship amount"),
                            onChanged: (val) => scholarshipAmount = double.tryParse(val) ?? 0,
                          ),
                          const SizedBox(height: 16),
                        ],

                        // Paid Amount
                        _buildLabel("Paid Amount (₹)"),
                        TextFormField(
                          keyboardType: TextInputType.number,
                          decoration: _inputDecoration(hint: "Enter paid amount"),
                          onChanged: (val) => paidAmount = double.tryParse(val) ?? 0,
                        ),
                        const SizedBox(height: 16),

                        // Payment Mode
                        _buildLabel("Payment Mode"),
                        DropdownButtonFormField<String>(
                          value: paymentMode,
                          decoration: _inputDecoration(),
                          items: ['cash', 'online', 'upi', 'dd', 'cheque'].map((m) => DropdownMenuItem(value: m, child: Text(m.toUpperCase()))).toList(),
                          onChanged: (val) => paymentMode = val!,
                        ),
                        const SizedBox(height: 16),

                        // Transaction ID
                        _buildLabel("Transaction ID (Optional)"),
                        TextFormField(
                          decoration: _inputDecoration(hint: "Enter transaction reference"),
                          onChanged: (val) => transactionId = val,
                        ),
                        const SizedBox(height: 16),

                        // Remarks
                        _buildLabel("Remarks (Optional)"),
                        TextFormField(
                          decoration: _inputDecoration(hint: "Any additional notes"),
                          maxLines: 2,
                          onChanged: (val) => remarks = val,
                        ),
                        const SizedBox(height: 24),

                        // Submit Button
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            onPressed: () => _saveFeeRecord(
                              studentId: studentId,
                              academicYear: academicYear,
                              semester: semester,
                              totalFee: totalFee,
                              paidAmount: paidAmount,
                              scholarship: scholarship,
                              scholarshipAmount: scholarshipAmount,
                              paymentMode: paymentMode,
                              transactionId: transactionId,
                              remarks: remarks,
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0D47A1),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            child: Text("Save Fee Record", style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text, style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.grey.shade700)),
    );
  }

  InputDecoration _inputDecoration({String? hint}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.outfit(color: Colors.grey.shade400),
      filled: true,
      fillColor: Colors.grey.shade50,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF0D47A1), width: 1.5)),
    );
  }

  Future<void> _saveFeeRecord({
    required String studentId,
    required String academicYear,
    required int semester, // Now represents year of study (1-4)
    required double totalFee,
    required double paidAmount,
    required String scholarship,
    required double scholarshipAmount,
    required String paymentMode,
    String? transactionId,
    String? remarks,
  }) async {
    if (totalFee <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter a valid total fee amount"), backgroundColor: Colors.red),
      );
      return;
    }

    try {
      // Get student details for denormalization
      final studentDoc = await _db.collection('students').doc(studentId).get();
      final studentData = studentDoc.data() ?? {};
      final studentNameFull = studentData['name'] ?? 'Unknown';
      final studentRegNo = studentData['registerNo'] ?? 'Unknown';
      final studentDept = (studentData['department'] ?? 'General').toString().toUpperCase();

      // Check if record exists for this student, academic year, and year of study
      final existingQuery = await _db
          .collection('students')
          .doc(studentId)
          .collection('fees')
          .where('academicYear', isEqualTo: academicYear)
          .where('year', isEqualTo: semester) // 'semester' variable now represents year
          .limit(1)
          .get();

      if (existingQuery.docs.isNotEmpty) {
        // Update existing record - add to cumulative totals
        final existingDoc = existingQuery.docs.first;
        final existingData = existingDoc.data();
        
        final existingTotalFee = (existingData['totalFee'] ?? 0).toDouble();
        final existingPaidAmount = (existingData['paidAmount'] ?? 0).toDouble();
        final existingScholarshipAmount = (existingData['scholarshipAmount'] ?? 0).toDouble();
        
        // Cumulative totals
        final newTotalFee = existingTotalFee + totalFee;
        final newPaidAmount = existingPaidAmount + paidAmount;
        final newScholarshipAmount = existingScholarshipAmount + scholarshipAmount;
        final newPendingAmount = newTotalFee - newScholarshipAmount - newPaidAmount;
        
        String status;
        if (newPendingAmount <= 0) {
          status = 'paid';
        } else if (newPaidAmount > 0) {
          status = 'partial';
        } else {
          status = 'pending';
        }
        
        await existingDoc.reference.update({
          'totalFee': newTotalFee,
          'paidAmount': newPaidAmount,
          'scholarshipAmount': newScholarshipAmount,
          'pendingAmount': newPendingAmount > 0 ? newPendingAmount : 0,
          'status': status,
          'paymentMode': paymentMode,
          'transactionId': transactionId,
          'paidDate': newPaidAmount > 0 ? Timestamp.now() : null,
          'updatedBy': FirebaseAuth.instance.currentUser?.uid,
          'updatedAt': FieldValue.serverTimestamp(),
          'remarks': (existingData['remarks'] ?? '') + (remarks != null ? '\n$remarks' : ''),
        });

        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Fee record updated! Total: ₹${newTotalFee.toStringAsFixed(0)}, Paid: ₹${newPaidAmount.toStringAsFixed(0)}, Remaining: ₹${(newPendingAmount > 0 ? newPendingAmount : 0).toStringAsFixed(0)}"),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        // Create new record
        final pendingAmount = totalFee - scholarshipAmount - paidAmount;
        String status;
        if (pendingAmount <= 0) {
          status = 'paid';
        } else if (paidAmount > 0) {
          status = 'partial';
        } else {
          status = 'pending';
        }

        await _db.collection('students').doc(studentId).collection('fees').add({
          'studentId': studentId,
          'studentName': studentNameFull,
          'registerNo': studentRegNo,
          'department': studentDept,
          'dept': studentDept, // Legacy support
          'academicYear': academicYear,
          'year': semester, // Store as 'year' field
          'semester': semester, // Keep for backward compatibility
          'totalFee': totalFee,
          'paidAmount': paidAmount,
          'pendingAmount': pendingAmount > 0 ? pendingAmount : 0,
          'status': status,
          'scholarship': scholarship,
          'scholarshipAmount': scholarshipAmount,
          'paymentMode': paymentMode,
          'transactionId': transactionId,
          'paidDate': paidAmount > 0 ? Timestamp.now() : null,
          'updatedBy': FirebaseAuth.instance.currentUser?.uid,
          'updatedAt': FieldValue.serverTimestamp(),
          'remarks': remarks,
        });

        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Fee record saved successfully!"), backgroundColor: Colors.green),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
        );
      }
    }
  }
}
