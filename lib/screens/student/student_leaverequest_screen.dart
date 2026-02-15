import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:intl/intl.dart';
import '../../widgets/skeleton_loader.dart';

class StudentLeaveRequestScreen extends StatefulWidget {
  const StudentLeaveRequestScreen({super.key});

  @override
  State<StudentLeaveRequestScreen> createState() => _StudentLeaveRequestScreenState();
}

class _StudentLeaveRequestScreenState extends State<StudentLeaveRequestScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final reasonController = TextEditingController();
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? selectedFacultyId;
  String? selectedFacultyName;
  DateTime? fromDate;
  DateTime? toDate;
  bool _isSubmitting = false;

  late TabController _tabController;

  // Pagination
  static const _pageSize = 10;
  String _selectedStatus = 'All';
  final List<String> _statuses = ['All', 'pending', 'approved', 'rejected'];
  final PagingController<DocumentSnapshot?, Map<String, dynamic>> _pagingController =
      PagingController(firstPageKey: null);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _pagingController.addPageRequestListener((pageKey) {
      _fetchLeaveHistory(pageKey);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _pagingController.dispose();
    reasonController.dispose();
    super.dispose();
  }

  Future<void> _fetchLeaveHistory(DocumentSnapshot? pageKey) async {
    final user = _auth.currentUser;
    if (user == null) {
      _pagingController.appendLastPage([]);
      return;
    }

    try {
      final fetchLimit = _pageSize * 3;
      final bool hasStatusFilter = _selectedStatus != 'All';

      debugPrint('📋 [LeaveHistory] _fetchPage called | pageKey: ${pageKey != null ? "cursor" : "null (first page)"} | status=$_selectedStatus');

      List<Map<String, dynamic>> filteredItems = [];
      DocumentSnapshot? currentCursor = pageKey;
      bool isFirestoreExhausted = false;
      int fetchRound = 0;

      while (filteredItems.length < _pageSize && !isFirestoreExhausted) {
        fetchRound++;

        Query query = _db.collection('students').doc(user.uid).collection('leave_requests');
        query = query.orderBy('requestedAt', descending: true).limit(fetchLimit);

        if (currentCursor != null) {
          query = query.startAfterDocument(currentCursor);
        }

        final snapshot = await query.get();

        debugPrint('📋 [LeaveHistory] Round $fetchRound: fetched ${snapshot.docs.length} docs (limit=$fetchLimit)');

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

          // Status filter (case-insensitive)
          if (hasStatusFilter) {
            final status = (data['status'] ?? 'pending').toString().toLowerCase();
            if (status != _selectedStatus.toLowerCase()) continue;
          }

          filteredItems.add(data);
        }

        debugPrint('📋 [LeaveHistory] Round $fetchRound: after filter => ${filteredItems.length} matched | exhausted=$isFirestoreExhausted');

        if (!hasStatusFilter) break;

        if (fetchRound >= 5) {
          isFirestoreExhausted = true;
          break;
        }
      }

      debugPrint('📋 [LeaveHistory] Final: ${filteredItems.length} items | isLastPage=$isFirestoreExhausted');

      if (isFirestoreExhausted) {
        _pagingController.appendLastPage(filteredItems);
      } else {
        final pageItems = filteredItems.length > _pageSize
            ? filteredItems.sublist(0, _pageSize)
            : filteredItems;
        _pagingController.appendPage(pageItems, currentCursor);
      }
    } catch (error) {
      debugPrint('❌ [LeaveHistory] _fetchPage error: $error');
      _pagingController.error = error;
    }
  }

  Future<void> submitLeave() async {
    final user = _auth.currentUser;
    if (user == null || fromDate == null || toDate == null || selectedFacultyId == null) {
       ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please fill all details")));
       return;
    }

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      // Fetch student name if displayName is null
      String stuName = user.displayName ?? "Unknown Student";
      String dept = "General";
      String regNo = "N/A";
      
      final stuDoc = await _db.collection("students").doc(user.uid).get();
      if (stuDoc.exists) {
        final data = stuDoc.data()!;
        stuName = data['name'] ?? stuName;
        dept = (data['department'] ?? dept).toLowerCase();
        regNo = data['registerNo'] ?? regNo;
      }

      final batch = _db.batch();
      final facultyRef = _db.collection("faculty").doc(selectedFacultyId).collection("leave_requests").doc();
      final studentRef = _db.collection("students").doc(user.uid).collection("leave_requests").doc(facultyRef.id);

      final leaveData = {
        "studentId": user.uid,
        "studentName": stuName,
        "registerNo": regNo,
        "department": dept.toLowerCase(),
        "fromDate": fromDate,
        "toDate": toDate,
        "reason": reasonController.text.trim(),
        "status": "pending",
        "response": "",
        "viewed": false,
        "requestedAt": FieldValue.serverTimestamp(),
        "facultyId": selectedFacultyId,
        "facultyName": selectedFacultyName,
      };

      batch.set(facultyRef, leaveData);
      batch.set(studentRef, leaveData);

      await batch.commit();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Leave request submitted successfully!"), backgroundColor: Colors.green),
        );
        _resetForm();
        _pagingController.refresh(); // Refresh leave history
        _tabController.animateTo(1); // Switch to history tab
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _resetForm() {
    reasonController.clear();
    setState(() {
      fromDate = null;
      toDate = null;
      selectedFacultyId = null;
      selectedFacultyName = null;
    });
  }

  Future<void> pickDate(bool isFrom) async {
    DateTime? picked = await showDatePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDate: isFrom ? (fromDate ?? DateTime.now()) : (toDate ?? fromDate ?? DateTime.now()),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: Colors.blueAccent),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        if (isFrom) {
          fromDate = picked;
          if (toDate != null && toDate!.isBefore(fromDate!)) toDate = null;
        } else {
          toDate = picked;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text("Leave Management", style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.blueGrey.shade900,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.blueAccent,
          unselectedLabelColor: Colors.grey,
          indicatorColor: Colors.blueAccent,
          indicatorWeight: 3,
          tabs: const [
            Tab(text: "Request Leave", icon: Icon(Icons.add_circle_outline)),
            Tab(text: "My History", icon: Icon(Icons.history)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildRequestForm(),
          _buildLeaveHistory(),
        ],
      ),
    );
  }

  Widget _buildRequestForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSectionHeader("Request New Leave"),
            const SizedBox(height: 20),
            
            // Faculty Selector
            StreamBuilder<QuerySnapshot>(
              stream: _db.collection("faculty").snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Skeleton(height: 60, width: double.infinity, borderRadius: 12);
                final faculties = snapshot.data!.docs;
                return DropdownButtonFormField<String>(
                  value: selectedFacultyId,
                  decoration: _inputDecoration("Select Advisor/Faculty", Icons.person_outline),
                  onChanged: (val) {
                    setState(() {
                      selectedFacultyId = val;
                      selectedFacultyName = faculties.firstWhere((f) => f.id == val)['name'];
                    });
                  },
                  items: faculties.map((doc) {
                    return DropdownMenuItem(value: doc.id, child: Text(doc['name']));
                  }).toList(),
                  validator: (v) => v == null ? "Please select faculty" : null,
                );
              },
            ),
            const SizedBox(height: 20),

            // Date Pickers
            Row(
              children: [
                Expanded(child: _buildDateTile("From Date", fromDate, () => pickDate(true))),
                const SizedBox(width: 16),
                Expanded(child: _buildDateTile("To Date", toDate, () => pickDate(false))),
              ],
            ),
            const SizedBox(height: 20),

            // Reason field
            TextFormField(
              controller: reasonController,
              maxLines: 4,
              decoration: _inputDecoration("Reason for Leave", Icons.description_outlined),
              validator: (val) => val!.isEmpty ? "Please provide a reason" : null,
            ),
            
            const SizedBox(height: 32),
            
            ElevatedButton(
              onPressed: _isSubmitting ? null : submitLeave,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 0,
              ),
              child: _isSubmitting 
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Text("Submit Request", style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildLeaveHistory() {
    final user = _auth.currentUser;
    if (user == null) return const Center(child: Text("Not Logged In"));

    return Column(
      children: [
        // Status Filter Chips
        Container(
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
                    ? Colors.green
                    : status == 'rejected'
                        ? Colors.red
                        : status == 'pending'
                            ? Colors.orange
                            : Colors.blueAccent;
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
                      debugPrint('🔍 [LeaveHistory] Status filter changed: $_selectedStatus');
                      _pagingController.refresh();
                    },
                  ),
                );
              },
            ),
          ),
        ),
        // Paginated Leave List
        Expanded(
          child: PagedListView<DocumentSnapshot?, Map<String, dynamic>>(
            pagingController: _pagingController,
            padding: const EdgeInsets.all(16),
            builderDelegate: PagedChildBuilderDelegate<Map<String, dynamic>>(
              itemBuilder: (context, data, index) => _buildHistoryCard(data),
              firstPageProgressIndicatorBuilder: (_) => Column(
                children: List.generate(5, (_) => const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: SkeletonListTile(),
                )),
              ),
              newPageProgressIndicatorBuilder: (_) => const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: CircularProgressIndicator(),
                ),
              ),
              noItemsFoundIndicatorBuilder: (_) => _buildEmptyHistory(),
              firstPageErrorIndicatorBuilder: (_) => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, size: 48, color: Colors.red.shade300),
                    const SizedBox(height: 12),
                    Text('Error loading history', style: GoogleFonts.outfit(color: Colors.red)),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => _pagingController.retryLastFailedRequest(),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryCard(Map<String, dynamic> data) {
    final status = data['status'] ?? 'pending';
    final Color statusColor = status == 'approved' ? Colors.green : status == 'rejected' ? Colors.red : Colors.orange;
    final from = (data['fromDate'] as Timestamp?)?.toDate();
    final to = (data['toDate'] as Timestamp?)?.toDate();

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Faculty Advisor", style: TextStyle(color: Colors.grey.shade500, fontSize: 11, fontWeight: FontWeight.bold)),
                    Text(data['facultyName'] ?? "Unknown", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                  child: Text(status.toString().toUpperCase(), style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 10)),
                ),
              ],
            ),
            const Divider(height: 32),
            Row(
              children: [
                const Icon(Icons.calendar_month_outlined, size: 16, color: Colors.blueAccent),
                const SizedBox(width: 8),
                Text(
                  "${from != null ? DateFormat('MMM d').format(from) : '?'} - ${to != null ? DateFormat('MMM d').format(to) : '?'}",
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                const Spacer(),
                Text(
                  from != null && to != null ? "${to.difference(from).inDays + 1} Days" : "",
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text("Reason:", style: TextStyle(color: Colors.grey.shade500, fontSize: 11, fontWeight: FontWeight.bold)),
            Text(data['reason'] ?? "No reason", maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14)),
            
            if (status != 'pending' && data['response'] != null && data['response'].toString().isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(12)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("ADVISOR REMARK", style: TextStyle(color: Colors.grey.shade400, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1)),
                    const SizedBox(height: 4),
                    Text(data['response'], style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade700, fontStyle: FontStyle.italic)),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDateTile(String label, DateTime? date, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(color: Colors.grey.shade500, fontSize: 11, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.event, size: 18, color: date == null ? Colors.grey : Colors.blueAccent),
                const SizedBox(width: 8),
                Text(
                  date != null ? DateFormat('dd/MM/yyyy').format(date) : "Select",
                  style: TextStyle(color: date == null ? Colors.grey : Colors.black87, fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: GoogleFonts.outfit(color: Colors.grey.shade600, fontSize: 14),
      prefixIcon: Icon(icon, color: Colors.blueAccent, size: 22),
      filled: true,
      fillColor: Colors.white,
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey.shade200)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.blueAccent, width: 1.5)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.redAccent)),
      focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.redAccent, width: 1.5)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(title, style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blueGrey.shade900));
  }

  Widget _buildEmptyHistory() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history_toggle_off_rounded, size: 80, color: Colors.grey.shade200),
          const SizedBox(height: 16),
          Text("No leave history found", style: TextStyle(color: Colors.grey.shade400, fontSize: 16)),
        ],
      ),
    );
  }
}

