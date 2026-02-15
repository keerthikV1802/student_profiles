import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/notice_model.dart';
import 'skeleton_loader.dart';
import 'animated_pagination.dart';

class NoticeBoardWidget extends StatefulWidget {
  final String? userRole;
  final String? userDept;
  final String? userYear;

  const NoticeBoardWidget({
    super.key,
    this.userRole,
    this.userDept,
    this.userYear,
  });

  @override
  State<NoticeBoardWidget> createState() => _NoticeBoardWidgetState();
}

class _NoticeBoardWidgetState extends State<NoticeBoardWidget> {
  String? _currentUserRole;
  String? _currentUserDept;
  String? _currentUserYear;
  bool _isLoadingUser = true;
  late Stream<QuerySnapshot> _noticeStream;
  int _displayLimit = 5; // Pagination limit

  @override
  void initState() {
    super.initState();
    _initStream();
    if (widget.userRole == null) {
      _loadUserContext();
    } else {
      _currentUserRole = widget.userRole;
      _currentUserDept = widget.userDept;
      _currentUserYear = widget.userYear;
      _isLoadingUser = false;
    }
  }

  void _initStream() {
    _noticeStream = FirebaseFirestore.instance
        .collection('notices')
        .orderBy('timestamp', descending: true)
        .limit(10)
        .snapshots();
  }

  Future<void> _loadUserContext() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    try {
      // Check users collection (Principal/Generic/Auth Role)
      var doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (doc.exists) {
        final data = doc.data()!;
        _currentUserRole = data['role'];
        _currentUserDept = data['department'] ?? data['dept'];
        if (_currentUserRole == 'student' && data['admissionYear'] != null) {
          final yearData = data['admissionYear'];
          final int admissionYear = (yearData is int) ? yearData : int.tryParse(yearData.toString()) ?? 0;
          _currentUserYear = _calculateCurrentYear(admissionYear);
        } else {
          _currentUserYear = data['currentYear']?.toString();
        }
      }
      
      // If role or dept still missing, try role-specific collections based on the known role
      if (_currentUserRole == null || _currentUserDept == null) {
        if (_currentUserRole == 'admin') {
          doc = await FirebaseFirestore.instance.collection('hod').doc(uid).get();
          if (doc.exists) {
            _currentUserDept ??= doc.data()?['department'];
          }
        } else if (_currentUserRole == 'faculty') {
          doc = await FirebaseFirestore.instance.collection('faculty').doc(uid).get();
          if (doc.exists) {
            _currentUserDept ??= doc.data()?['department'];
          }
        } else if (_currentUserRole == 'student') {
          doc = await FirebaseFirestore.instance.collection('students').doc(uid).get();
          if (doc.exists) {
            _currentUserDept ??= doc.data()?['department'];
            final yearData = doc.data()?['admissionYear'];
            final int admissionYear = (yearData is int) ? yearData : int.tryParse(yearData?.toString() ?? '') ?? 0;
            _currentUserYear ??= _calculateCurrentYear(admissionYear);
          }
        } else {
           // If role is still null, we have to try them one by one, but SKIP hod if we aren't sure
           // Actually, let's try faculty/student first as they are most common
           doc = await FirebaseFirestore.instance.collection('faculty').doc(uid).get();
           if (doc.exists) {
             _currentUserRole = 'Faculty';
             _currentUserDept = doc.data()?['department'];
           } else {
             doc = await FirebaseFirestore.instance.collection('students').doc(uid).get();
             if (doc.exists) {
               _currentUserRole = 'Student';
               _currentUserDept = doc.data()?['department'];
             }
           }
        }
      }
    } catch (e) {
      debugPrint("Error loading user context for notices: $e");
    }

    if (mounted) setState(() => _isLoadingUser = false);
  }

  bool _shouldShowNotice(Notice notice) {
    if (_currentUserRole == null) return false;
    
    // Principal can view ALL notices
    if (_currentUserRole?.toLowerCase() == 'principal') return true;
    
    // 1. Check Role
    bool roleMatch = notice.targetRoles.any((r) => r.toLowerCase() == _currentUserRole?.toLowerCase());
    if (!roleMatch) return false;

    // 2. Check Dept (case-insensitive)
    final userDeptLower = _currentUserDept?.toLowerCase() ?? '';
    bool deptMatch = notice.targetDepts.contains('All') || 
                     notice.targetDepts.any((d) => d.toLowerCase() == userDeptLower);
    if (!deptMatch) return false;

    // 3. Check Year (Only applies to Students)
    if (_currentUserRole?.toLowerCase() == 'student') {
        bool yearMatch = notice.targetYears.contains('All') || 
                         (_currentUserYear != null && notice.targetYears.contains(_currentUserYear));
        if (!yearMatch) return false;
    }

    return true;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingUser) {
      return Column(
        children: List.generate(3, (index) => const SkeletonListTile()),
      );
    }

        return StreamBuilder<QuerySnapshot>(
          stream: _noticeStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _buildErrorState(snapshot.error.toString());
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              // Only show placeholder if we don't have existing data
              if (!snapshot.hasData) return _buildPlaceholder();
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return _buildEmptyState();
            }

            final allNotices = snapshot.data!.docs.map((d) {
              // Handle server timestamp latency: If null, don't crash, use current time
              return Notice.fromFirestore(d);
            }).toList();

            final filteredNotices = allNotices.where(_shouldShowNotice).toList();

            if (filteredNotices.isEmpty) {
              return _buildEmptyState();
            }

            return Container(
              decoration: BoxDecoration(
                // Claymorphism container
                color: const Color(0xFFE8EDF2),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  // Outer shadow (bottom-right) - darker
                  BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 15, offset: const Offset(6, 6)),
                  // Outer highlight (top-left) - lighter
                  BoxShadow(color: Colors.white.withOpacity(0.3), blurRadius: 15, offset: const Offset(-6, -6)),
                ],
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withOpacity(0.15),
                    const Color(0xFFE8EDF2),
                    Colors.black.withOpacity(0.02),
                  ],
                  stops: const [0.0, 0.4, 1.0],
                ),
              ),
              child: Column(
                children: [
                  ListView.separated(
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filteredNotices.take(_displayLimit).length,
                    separatorBuilder: (context, index) => Divider(height: 1, color: Colors.grey.shade100),
                    itemBuilder: (context, index) {
                      final notice = filteredNotices[index];
                      return AnimatedListItem(
                        index: index,
                        child: _buildNoticeItem(notice),
                      );
                    },
                  ),
                  // Load More Button
                  if (filteredNotices.length > _displayLimit)
                    Center(
                      child: LoadMoreButton(
                        onPressed: () {
                          setState(() => _displayLimit += 3);
                        },
                        text: "Load More (${filteredNotices.length - _displayLimit} remaining)",
                      ),
                    ),
                ],
              ),
            );
          },
        );
  }

  Widget _buildErrorState(String error) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(16)),
      child: Text("Error loading notices: $error", style: TextStyle(color: Colors.red.shade700, fontSize: 12)),
    );
  }

  Widget _buildNoticeItem(Notice notice) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        leading: CircleAvatar(
          radius: 18,
          backgroundColor: Colors.blue.shade50,
          child: Icon(Icons.campaign_rounded, size: 20, color: Colors.blue.shade700),
        ),
        title: Text(
          notice.title,
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13, color: const Color(0xFF1F2937)),
        ),
        subtitle: Text(
          "${notice.posterName} • ${DateFormat('d MMM, h:mm a').format(notice.timestamp)}",
          style: GoogleFonts.outfit(color: Colors.grey.shade500, fontSize: 11, fontWeight: FontWeight.w400),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              notice.content,
              style: GoogleFonts.outfit(color: const Color(0xFF4B5563), fontSize: 13, height: 1.5),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildTag(notice.posterRole, Colors.indigo.shade50, Colors.indigo.shade700),
              const SizedBox(width: 8),
              if (notice.targetDepts.contains('All'))
                _buildTag("All Depts", Colors.green.shade50, Colors.green.shade700)
              else
                _buildTag(notice.targetDepts.join(", "), Colors.green.shade50, Colors.green.shade700),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTag(String text, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(6)),
      child: Text(
        text,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: textColor),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Column(
      children: List.generate(3, (index) => const SkeletonListTile()),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(30),
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        children: [
          Icon(Icons.info_outline, color: Colors.grey.shade300, size: 40),
          const SizedBox(height: 12),
          Text(
            "No active notices for you",
            style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
          ),
        ],
      ),
    );
  }

  String _calculateCurrentYear(int admissionYear) {
    if (admissionYear == 0) return 'N/A';
    final now = DateTime.now();
    int yearDiff = now.year - admissionYear;
    if (now.month < 6) yearDiff -= 1;
    int currentYear = yearDiff + 1;
    if (currentYear <= 0) return 'Not Started';
    if (currentYear > 4) return 'Passed Out';
    return '$currentYear';
  }
}
