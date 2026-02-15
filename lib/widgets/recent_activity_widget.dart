import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'animated_pagination.dart';
import 'skeleton_loader.dart';

/// A reusable Recent Activity widget that displays audit logs
/// with pagination and animated list items.
/// Can be used across Admin, Faculty, Principal home screens.
class RecentActivityWidget extends StatefulWidget {
  final String? title;
  final int initialLimit;
  final int loadMoreIncrement;

  const RecentActivityWidget({
    super.key,
    this.title = "Recent Activity",
    this.initialLimit = 5,
    this.loadMoreIncrement = 3,
  });

  @override
  State<RecentActivityWidget> createState() => _RecentActivityWidgetState();
}

class _RecentActivityWidgetState extends State<RecentActivityWidget> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  late int _displayLimit;

  @override
  void initState() {
    super.initState();
    _displayLimit = widget.initialLimit;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.title != null && widget.title!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              widget.title!,
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade800,
              ),
            ),
          ),
        StreamBuilder<QuerySnapshot>(
          stream: _db
              .collection('audit_logs')
              .orderBy('timestamp', descending: true)
              .limit(50)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Skeleton(
                height: 120,
                width: double.infinity,
                borderRadius: 16,
              );
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return _buildEmptyState();
            }

            return _buildActivityList(snapshot.data!.docs);
          },
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFFE8EDF2),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 12,
            offset: const Offset(5, 5),
          ),
          BoxShadow(
            color: Colors.white.withOpacity(0.2),
            blurRadius: 12,
            offset: const Offset(-1, -1),
          ),
        ],
      ),
      child: Center(
        child: Text(
          "No recent activity",
          style: GoogleFonts.outfit(color: Colors.grey.shade500),
        ),
      ),
    );
  }

  Widget _buildActivityList(List<QueryDocumentSnapshot> docs) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFE8EDF2),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 12,
            offset: const Offset(5, 5),
          ),
          BoxShadow(
            color: Colors.white.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(-5, -5),
          ),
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
          ...docs.take(_displayLimit).toList().asMap().entries.map((entry) {
            final index = entry.key;
            final doc = entry.value;
            final data = doc.data() as Map<String, dynamic>;
            
            return AnimatedListItem(
              index: index,
              child: _buildActivityItem(data),
            );
          }),
          // Load More Button
          if (docs.length > _displayLimit)
            Center(
              child: LoadMoreButton(
                onPressed: () {
                  setState(() => _displayLimit += widget.loadMoreIncrement);
                },
                text: "Load More (${docs.length - _displayLimit} more)",
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildActivityItem(Map<String, dynamic> data) {
    final action = data['action'] ?? 'Action';
    final details = data['details'] ?? 
                    data['studentName'] ?? 
                    data['target'] ?? 
                    data['description'] ?? '';
    final user = data['userName'] ?? 
                 data['performedBy'] ?? 
                 data['user'] ?? '';
    final studentName = data['studentName'] ?? data['targetName'] ?? '';
    final timestamp = (data['timestamp'] as Timestamp?)?.toDate();
    final timeStr = timestamp != null
        ? DateFormat('MMM d, h:mm a').format(timestamp)
        : '';

    // Build a meaningful display string
    String displayDetails = '';
    if (studentName.toString().isNotEmpty) {
      displayDetails = studentName.toString();
    } else if (details.toString().isNotEmpty) {
      displayDetails = details.toString();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: _getLogColor(action).withOpacity(0.15),
            child: Icon(
              _getLogIcon(action),
              color: _getLogColor(action),
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Line 1: Action with user
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        user.toString().isNotEmpty ? "$action by $user" : action,
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: Colors.grey.shade800,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      timeStr,
                      style: GoogleFonts.outfit(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                // Line 2: Details
                if (displayDetails.isNotEmpty)
                  Text(
                    displayDetails,
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _getLogIcon(String action) {
    if (action.toLowerCase().contains('leave')) return Icons.event_note_rounded;
    if (action.toLowerCase().contains('student')) return Icons.person_rounded;
    if (action.toLowerCase().contains('task')) return Icons.assignment_rounded;
    if (action.toLowerCase().contains('notice')) return Icons.campaign_rounded;
    if (action.toLowerCase().contains('fee')) return Icons.receipt_long_rounded;
    return Icons.history_rounded;
  }

  Color _getLogColor(String action) {
    if (action.toLowerCase().contains('leave')) return const Color(0xFF43A047);
    if (action.toLowerCase().contains('student')) return const Color(0xFF1E88E5);
    if (action.toLowerCase().contains('task')) return const Color(0xFF5C6BC0);
    if (action.toLowerCase().contains('notice')) return const Color(0xFFE53935);
    if (action.toLowerCase().contains('fee')) return const Color(0xFFFF9800);
    return const Color(0xFF00897B);
  }
}
