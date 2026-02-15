import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'facultystudent_details_screen.dart';

class ViewStudentsScreen extends StatefulWidget {
  const ViewStudentsScreen({Key? key}) : super(key: key);

  @override
  State<ViewStudentsScreen> createState() => _ViewStudentsScreenState();
}

class _ViewStudentsScreenState extends State<ViewStudentsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  String _selectedDept = 'All';
  final List<String> _departments = ['All', 'CSE', 'ECE', 'EEE', 'MECH', 'CIVIL', 'IT', 'AI&DS'];
  String _searchType = 'Name';
  String? _role;
  String? _dept;

  // For Name & Register No searches (non-paginated)
  bool _loading = false;
  List<QueryDocumentSnapshot> _results = [];
  bool _hasSearched = false; // tracks whether a non-paginated search was triggered

  // For Year search (paginated)
  static const _pageSize = 10;
  bool _yearPaginationActive = false;
  String _yearQuery = '';
  final PagingController<DocumentSnapshot?, Map<String, dynamic>> _pagingController =
      PagingController(firstPageKey: null);

  @override
  void initState() {
    super.initState();
    _initUserMeta();
    _pagingController.addPageRequestListener((pageKey) {
      _fetchYearPage(pageKey);
    });
  }

  @override
  void dispose() {
    _pagingController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _initUserMeta() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final userDoc = await _db.collection('users').doc(uid).get();

    if (!mounted) return;

    if (userDoc.exists) {
      final data = userDoc.data();
      String role = data?['role'] as String? ?? '';
      String? dept = data?['department'] as String? ?? data?['dept'] as String?;

      if (role == 'admin' && (dept == null || dept.isEmpty)) {
        final hodDoc = await _db.collection('hod').doc(uid).get();
        if (hodDoc.exists) {
          dept = hodDoc.data()?['department'] as String?;
        }
      }

      setState(() {
        _role = role;
        _dept = dept?.toUpperCase();
        if ((_role == 'faculty' || _role == 'admin') && _dept != null && _dept!.isNotEmpty) {
          _selectedDept = _dept!;
        }
      });
    }
  }

  // ── Year search (paginated) ────────────────────────────────────────────

  Future<void> _fetchYearPage(DocumentSnapshot? pageKey) async {
    try {
      final fetchLimit = _pageSize * 3;
      final bool hasDeptFilter = _selectedDept != 'All';

      debugPrint('📋 [StudentDir] _fetchYearPage | pageKey: ${pageKey != null ? "cursor" : "null (first)"} | year=$_yearQuery dept=$_selectedDept');

      List<Map<String, dynamic>> filteredItems = [];
      DocumentSnapshot? currentCursor = pageKey;
      bool isFirestoreExhausted = false;
      int fetchRound = 0;

      while (filteredItems.length < _pageSize && !isFirestoreExhausted) {
        fetchRound++;

        Query query = _db.collection('students');

        // Year filter at Firestore level — match both string and int formats
        final int? yearInt = int.tryParse(_yearQuery);
        final List<dynamic> searchValues = [_yearQuery];
        if (yearInt != null) searchValues.add(yearInt);
        
        // Use whereIn to catch both types in one query
        query = query.where('currentYear', whereIn: searchValues.toSet().toList());
        query = query.orderBy('name').limit(fetchLimit);

        if (currentCursor != null) {
          query = query.startAfterDocument(currentCursor);
        }

        final snapshot = await query.get();

        debugPrint('📋 [StudentDir] Round $fetchRound: fetched ${snapshot.docs.length} docs (limit=$fetchLimit)');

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
          data['__docId'] = doc.id;

          // Department filter (case-insensitive + check both "department" and "dept" fields)
          if (hasDeptFilter) {
            final deptValue = (data['department'] ?? data['dept'] ?? '').toString().toUpperCase();
            if (deptValue != _selectedDept.toUpperCase()) continue;
          }

          filteredItems.add(data);
        }

        debugPrint('📋 [StudentDir] Round $fetchRound: after in-memory filter => ${filteredItems.length} matched | exhausted=$isFirestoreExhausted');

        // If no dept filter, Firestore whereIn is enough
        if (!hasDeptFilter) break;

        if (fetchRound >= 5) {
          isFirestoreExhausted = true;
          break;
        }
      }

      debugPrint('📋 [StudentDir] Final: ${filteredItems.length} items | isLastPage=$isFirestoreExhausted');

      if (isFirestoreExhausted) {
        _pagingController.appendLastPage(filteredItems);
      } else {
        final pageItems = filteredItems.length > _pageSize
            ? filteredItems.sublist(0, _pageSize)
            : filteredItems;
        _pagingController.appendPage(pageItems, currentCursor);
      }
    } catch (error) {
      debugPrint('❌ [StudentDir] _fetchYearPage error: $error');
      _pagingController.error = error;
    }
  }

  // ── Name / Register No search (non-paginated) ─────────────────────────

  Future<void> _performSearch() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) {
      setState(() {
        _results = [];
        _hasSearched = false;
        _yearPaginationActive = false;
      });
      return;
    }

    // If Year search, switch to paginated mode
    if (_searchType == 'Year') {
      setState(() {
        _yearQuery = query;
        _yearPaginationActive = true;
        _hasSearched = false;
        _results = [];
      });
      debugPrint('🔍 [StudentDir] Year search triggered: "$query" | dept=$_selectedDept');
      _pagingController.refresh();
      return;
    }

    // Non-paginated search (Name / Register No)
    setState(() {
      _loading = true;
      _results = [];
      _yearPaginationActive = false;
      _hasSearched = true;
    });

    try {
      final base = _db.collection('students');
      final bool hasDeptFilter = _selectedDept != 'All';
      
      debugPrint('🔍 [StudentDir] Non-paginated search: "$query" | type=$_searchType | dept=$_selectedDept');

      QuerySnapshot snap;
      if (_searchType == 'Name') {
        // Fetch all students (or we could limit, but Name search usually needs broad match)
        snap = await base.get();
        final queryLower = query.toLowerCase();
        
        final filteredDocs = snap.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          // Apply Name filter
          final name = (data['name'] ?? '').toString().toLowerCase();
          if (!name.contains(queryLower)) return false;
          
          // Apply Department filter in-memory (case-insensitive + check both fields)
          if (hasDeptFilter) {
            final deptValue = (data['department'] ?? data['dept'] ?? '').toString().toUpperCase();
            if (deptValue != _selectedDept.toUpperCase()) return false;
          }
          return true;
        }).toList();
        
        setState(() => _results = filteredDocs);
        return;
      } else {
        // Register No search
        snap = await base.where('registerNo', isEqualTo: query).get();
        if (snap.docs.isEmpty) {
          snap = await base.where('uid', isEqualTo: query).get();
        }
        
        // Apply Department filter in-memory for consistency
        if (hasDeptFilter) {
          final filteredDocs = snap.docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final deptValue = (data['department'] ?? data['dept'] ?? '').toString().toUpperCase();
            return deptValue == _selectedDept.toUpperCase();
          }).toList();
          setState(() => _results = filteredDocs);
        } else {
          setState(() => _results = snap.docs);
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Search failed: $e'), backgroundColor: Colors.red));
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: CustomScrollView(
        slivers: [
          // Premium Gradient Header
          SliverAppBar(
            expandedHeight: 120,
            floating: false,
            pinned: true,
            backgroundColor: const Color(0xFF00695C),
            leading: Navigator.canPop(context)
                ? IconButton(
                    icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  )
                : null,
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
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          "Student Directory",
                          style: GoogleFonts.outfit(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _dept != null ? "Showing students from $_dept" : "Search for students",
                          style: GoogleFonts.outfit(fontSize: 14, color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Search Section
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Search Input
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: TextField(
                      controller: _searchController,
                      onSubmitted: (_) => _performSearch(),
                      style: GoogleFonts.outfit(),
                      decoration: InputDecoration(
                        hintText: 'Search for students...',
                        hintStyle: GoogleFonts.outfit(color: Colors.grey.shade400),
                        prefixIcon: Icon(Icons.search_rounded, color: Colors.grey.shade400),
                        suffixIcon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_searchController.text.isNotEmpty)
                              IconButton(
                                icon: Icon(Icons.close_rounded, color: Colors.grey.shade400, size: 20),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {
                                    _results = [];
                                    _hasSearched = false;
                                    _yearPaginationActive = false;
                                  });
                                },
                              ),
                            Container(
                              margin: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color(0xFF00695C),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: IconButton(
                                icon: const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 20),
                                onPressed: _performSearch,
                              ),
                            ),
                          ],
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      ),
                      onChanged: (_) => setState(() {}), // update clear button visibility
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Department Filter for Principal
                  if (_role != 'faculty' && _role != 'admin')
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedDept,
                          isExpanded: true,
                          icon: const Icon(Icons.keyboard_arrow_down_rounded),
                          items: _departments.map((d) => DropdownMenuItem(
                            value: d,
                            child: Text(d, style: GoogleFonts.outfit()),
                          )).toList(),
                          onChanged: (val) => setState(() => _selectedDept = val!),
                        ),
                      ),
                    )
                  else if (_dept != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00695C).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.business_rounded, size: 16, color: const Color(0xFF00695C)),
                          const SizedBox(width: 8),
                          Text(
                            'Department: $_dept',
                            style: GoogleFonts.outfit(color: const Color(0xFF00695C), fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  
                  // Search Type Chips
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: ['Name', 'Register No', 'Year'].map((type) {
                      final bool isSelected = _searchType == type;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          child: ChoiceChip(
                            label: Text(type, style: GoogleFonts.outfit(
                              fontSize: 12,
                              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                            )),
                            selected: isSelected,
                            onSelected: (val) {
                              if (val) {
                                setState(() {
                                  _searchType = type;
                                  _results = [];
                                  _hasSearched = false;
                                  _yearPaginationActive = false;
                                });
                              }
                            },
                            selectedColor: const Color(0xFF00695C).withOpacity(0.15),
                            backgroundColor: Colors.grey.shade100,
                            labelStyle: TextStyle(
                              color: isSelected ? const Color(0xFF00695C) : Colors.grey.shade600,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: BorderSide(
                                color: isSelected ? const Color(0xFF00695C) : Colors.transparent,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),

          // Loading Indicator (non-paginated only)
          if (_loading)
            const SliverToBoxAdapter(
              child: LinearProgressIndicator(color: Color(0xFF00695C)),
            ),

          // Results: Year search (paginated) or Name/RegNo search (non-paginated)
          if (_yearPaginationActive)
            PagedSliverList<DocumentSnapshot?, Map<String, dynamic>>(
              pagingController: _pagingController,
              builderDelegate: PagedChildBuilderDelegate<Map<String, dynamic>>(
                itemBuilder: (context, data, index) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _buildResultCardFromMap(data),
                ),
                firstPageProgressIndicatorBuilder: (_) => const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator(color: Color(0xFF00695C))),
                ),
                newPageProgressIndicatorBuilder: (_) => const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: CircularProgressIndicator(color: Color(0xFF00695C)),
                  ),
                ),
                noItemsFoundIndicatorBuilder: (_) => _buildEmptyState(),
                firstPageErrorIndicatorBuilder: (_) => Center(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 60),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error_outline_rounded, size: 48, color: Colors.red.shade300),
                        const SizedBox(height: 12),
                        Text('Error loading students', style: GoogleFonts.outfit(color: Colors.red)),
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
            )
          else if (!_hasSearched && _results.isEmpty)
            SliverFillRemaining(child: _buildEmptyState())
          else if (_results.isEmpty && _hasSearched)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.search_off_rounded, size: 48, color: Colors.grey.shade400),
                    const SizedBox(height: 16),
                    Text('No students found', style: GoogleFonts.outfit(fontSize: 16, color: Colors.grey.shade600, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.all(20),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, i) => _buildResultCard(_results[i]),
                  childCount: _results.length,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.person_search_rounded, size: 48, color: Colors.grey.shade400),
          ),
          const SizedBox(height: 20),
          Text(
            'Search for students',
            style: GoogleFonts.outfit(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Enter a name, register number, or year',
            style: GoogleFonts.outfit(color: Colors.grey.shade400),
          ),
        ],
      ),
    );
  }

  // Build card from Map (paginated Year search)
  Widget _buildResultCardFromMap(Map<String, dynamic> data) {
    final docId = data['__docId'] ?? '';
    final name = (data['name'] ?? '(no name)').toString();
    final dept = (data['department'] ?? '-').toString();
    final photoBase64 = data['photo'] as String?;
    
    ImageProvider? imageProvider;
    if (photoBase64 != null && photoBase64.isNotEmpty) {
      try {
        final bytes = base64Decode(photoBase64.contains(',') ? photoBase64.split(',').last : photoBase64);
        imageProvider = MemoryImage(bytes);
      } catch (e) {}
    }

    final int admissionYear = (data['admissionYear'] is int)
        ? data['admissionYear']
        : int.tryParse(data['admissionYear']?.toString() ?? '') ?? 0;
    String yearString = (data['currentYear'] ?? '-').toString();
    if (admissionYear != 0) {
      final now = DateTime.now();
      int yearDiff = now.year - admissionYear;
      if (now.month < 6) yearDiff -= 1;
      int currentYear = yearDiff + 1;
      if (currentYear <= 0) yearString = 'Not Started';
      else if (currentYear > 4) yearString = 'Passed Out';
      else yearString = 'Year $currentYear';
    }

    return _buildCardUI(docId, name, dept, yearString, imageProvider);
  }

  // Build card from QueryDocumentSnapshot (non-paginated Name/RegNo search)
  Widget _buildResultCard(QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final name = (data['name'] ?? '(no name)').toString();
    final dept = (data['department'] ?? '-').toString();
    final photoBase64 = data['photo'] as String?;
    
    ImageProvider? imageProvider;
    if (photoBase64 != null && photoBase64.isNotEmpty) {
      try {
        final bytes = base64Decode(photoBase64.contains(',') ? photoBase64.split(',').last : photoBase64);
        imageProvider = MemoryImage(bytes);
      } catch (e) {}
    }

    final int admissionYear = (data['admissionYear'] is int)
        ? data['admissionYear']
        : int.tryParse(data['admissionYear']?.toString() ?? '') ?? 0;
    String yearString = (data['currentYear'] ?? '-').toString();
    if (admissionYear != 0) {
      final now = DateTime.now();
      int yearDiff = now.year - admissionYear;
      if (now.month < 6) yearDiff -= 1;
      int currentYear = yearDiff + 1;
      if (currentYear <= 0) yearString = 'Not Started';
      else if (currentYear > 4) yearString = 'Passed Out';
      else yearString = 'Year $currentYear';
    }

    return _buildCardUI(doc.id, name, dept, yearString, imageProvider);
  }

  // Shared card UI
  Widget _buildCardUI(String docId, String name, String dept, String yearString, ImageProvider? imageProvider) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => FacultyStudentDetailsScreen(studentId: docId),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Avatar
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: imageProvider == null
                        ? const LinearGradient(
                            colors: [Color(0xFF00695C), Color(0xFF26A69A)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : null,
                    borderRadius: BorderRadius.circular(16),
                    image: imageProvider != null
                        ? DecorationImage(image: imageProvider, fit: BoxFit.cover)
                        : null,
                  ),
                  child: imageProvider == null
                      ? Center(
                          child: Text(
                            name.isNotEmpty ? name[0].toUpperCase() : '?',
                            style: GoogleFonts.outfit(
                              fontWeight: FontWeight.bold,
                              fontSize: 22,
                              color: Colors.white,
                            ),
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 16),
                // Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.grey.shade800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFF00695C).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              dept,
                              style: GoogleFonts.outfit(
                                color: const Color(0xFF00695C),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.amber.shade50,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              yearString,
                              style: GoogleFonts.outfit(
                                color: Colors.amber.shade800,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Arrow
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
