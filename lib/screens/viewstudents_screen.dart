import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'facultystudent_details_screen.dart';

class ViewStudentsScreen extends StatefulWidget {
  const ViewStudentsScreen({Key? key}) : super(key: key);

  @override
  State<ViewStudentsScreen> createState() => _ViewStudentsScreenState();
}

class _ViewStudentsScreenState extends State<ViewStudentsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedDept = 'All';
  final List<String> _departments = ['All', 'CSE', 'ECE', 'EEE', 'MECH', 'CIVIL', 'IT', 'AI&DS'];
  String _searchType = 'Name';
  String? _role;
  String? _dept;
  bool _loading = false;
  List<QueryDocumentSnapshot> _results = [];

  @override
  void initState() {
    super.initState();
    _initUserMeta();
  }

  Future<void> _initUserMeta() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final userDoc = await FirebaseFirestore.instance.collection('users').doc(uid).get();

    if (!mounted) return;

    if (userDoc.exists) {
      final data = userDoc.data();
      String role = data?['role'] as String? ?? '';
      String? dept = data?['department'] as String? ?? data?['dept'] as String?;

      // If HOD (admin), check hod collection for department if not in user doc
      if (role == 'admin' && (dept == null || dept.isEmpty)) {
        final hodDoc = await FirebaseFirestore.instance.collection('hod').doc(uid).get();
        if (hodDoc.exists) {
          dept = hodDoc.data()?['department'] as String?;
        }
      }

      setState(() {
        _role = role;
        // Normalize to uppercase for dropdown matching (CSE, ECE, etc.)
        _dept = dept?.toUpperCase();
        if ((_role == 'faculty' || _role == 'admin') && _dept != null && _dept!.isNotEmpty) {
          _selectedDept = _dept!;
        }
      });
    }
  }

  Future<void> _performSearch() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) {
      setState(() => _results = []);
      return;
    }

    setState(() {
      _loading = true;
      _results = [];
    });

    try {
      final base = FirebaseFirestore.instance.collection('students');
      Query q = base;

      // 1. Apply Department Filter
      if (_selectedDept != 'All') {
        q = q.where('department', isEqualTo: _selectedDept);
      }

      // 2. Apply Primary Search Filter
      QuerySnapshot snap;
      if (_searchType == 'Name') {
        // Fetch all students from the filtered department for case-insensitive search
        snap = await q.get();
        
        // Filter client-side with case-insensitive comparison
        final queryLower = query.toLowerCase();
        final filteredDocs = snap.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final name = (data['name'] ?? '').toString().toLowerCase();
          return name.contains(queryLower);
        }).toList();
        
        setState(() => _results = filteredDocs);
        setState(() => _loading = false);
        return; // Early return to avoid the final setState
      } else if (_searchType == 'Register No') {
        // Try Register No first within the department
        snap = await q.where('registerNo', isEqualTo: query).get();
        if (snap.docs.isEmpty) {
          // Then try UID
          snap = await q.where('uid', isEqualTo: query).get();
        }
      } else {
        // Year search - handle both string and int types
        snap = await q.where('currentYear', isEqualTo: query).get();
        if (snap.docs.isEmpty) {
          final int? yearInt = int.tryParse(query);
          if (yearInt != null) {
            snap = await q.where('currentYear', isEqualTo: yearInt).get();
          }
        }
      }

      setState(() => _results = snap.docs);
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
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Student Directory', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.blueGrey.shade900,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Search Header
          Container(
            padding: const EdgeInsets.all(20),
            color: Colors.white,
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onSubmitted: (_) => _performSearch(),
                  decoration: InputDecoration(
                    hintText: 'Search for students...',
                    prefixIcon: const Icon(Icons.search, color: Colors.blueGrey),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.send_rounded, color: Colors.blue),
                      onPressed: _performSearch,
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade100,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    contentPadding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
                if (_role != 'faculty' && _role != 'admin')
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: DropdownButtonFormField<String>(
                      value: _selectedDept,
                      decoration: InputDecoration(
                        labelText: 'Department',
                        prefixIcon: const Icon(Icons.business_rounded, color: Colors.blueGrey),
                        filled: true,
                        fillColor: Colors.grey.shade100,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      ),
                      items: _departments.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                      onChanged: (val) => setState(() => _selectedDept = val!),
                    ),
                  )
                else if (_dept != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Icon(Icons.business_rounded, size: 16, color: Colors.blue.shade700),
                        const SizedBox(width: 8),
                        Text('Department: $_dept',
                            style: TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: ['Name', 'Register No', 'Year'].map((type) {
                    final bool isSelected = _searchType == type;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(type),
                        selected: isSelected,
                        onSelected: (val) {
                          if (val) setState(() => _searchType = type);
                        },
                        selectedColor: Colors.blue.shade100,
                        backgroundColor: Colors.transparent,
                        labelStyle: TextStyle(
                            color: isSelected ? Colors.blue.shade800 : Colors.blueGrey,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(color: isSelected ? Colors.blue.shade300 : Colors.grey.shade300),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          if (_loading) const LinearProgressIndicator(),

          Expanded(
            child: _results.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.person_search_outlined, size: 80, color: Colors.grey.shade200),
                        const SizedBox(height: 16),
                        Text('Enter search query to find students', style: TextStyle(color: Colors.grey.shade400)),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _results.length,
                    itemBuilder: (_, i) => _buildResultCard(_results[i]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultCard(QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final name = (data['name'] ?? '(no name)').toString();
    final dept = (data['department'] ?? '-').toString();
    
    final int admissionYear = (data['admissionYear'] is int) ? data['admissionYear'] : int.tryParse(data['admissionYear']?.toString() ?? '') ?? 0;
    String yearString = (data['currentYear'] ?? '-').toString();
    if (admissionYear != 0) {
      final now = DateTime.now();
      int yearDiff = now.year - admissionYear;
      if (now.month < 6) yearDiff -= 1;
      int currentYear = yearDiff + 1;
      if (currentYear <= 0) yearString = 'Not Started';
      else if (currentYear > 4) yearString = 'Passed Out';
      else yearString = '$currentYear';
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(12)),
          alignment: Alignment.center,
          child: Text(
            name.isNotEmpty ? name[0].toUpperCase() : '?',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.blue.shade800),
          ),
        ),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.business_outlined, size: 14, color: Colors.grey.shade400),
                const SizedBox(width: 4),
                Text(dept, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                const SizedBox(width: 12),
                Icon(Icons.calendar_today_outlined, size: 14, color: Colors.grey.shade400),
                const SizedBox(width: 4),
                Text(yearString, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
              ],
            ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right_rounded, color: Colors.blueGrey),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => FacultyStudentDetailsScreen(studentId: doc.id),
            ),
          );
        },
      ),
    );
  }
}
