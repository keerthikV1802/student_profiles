import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../widgets/skeleton_loader.dart';
import 'fee_management_screen.dart';
import 'fee_reports_screen.dart';
import 'scholarship_settings_screen.dart';

class PaymentEditorHome extends StatefulWidget {
  const PaymentEditorHome({super.key});

  @override
  State<PaymentEditorHome> createState() => _PaymentEditorHomeState();
}

class _PaymentEditorHomeState extends State<PaymentEditorHome> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  String _userName = "Payment Editor";

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
  }

  Future<void> _loadUserInfo() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final doc = await _db.collection('users').doc(uid).get();
    if (doc.exists && mounted) {
      setState(() {
        _userName = doc.data()?['name'] ?? "Payment Editor";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      drawer: _buildDrawer(),
      body: CustomScrollView(
        slivers: [
          // Premium Header
          SliverAppBar(
            expandedHeight: 200,
            floating: false,
            pinned: true,
            backgroundColor: const Color(0xFF0D47A1),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF0D47A1), Color(0xFF1565C0), Color(0xFF1976D2)],
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.verified_user_rounded, color: Colors.white, size: 14),
                                  const SizedBox(width: 6),
                                  Text(
                                    "Payment Editor",
                                    style: GoogleFonts.outfit(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          "Welcome back,",
                          style: GoogleFonts.outfit(fontSize: 14, color: Colors.white70),
                        ),
                        Text(
                          _userName,
                          style: GoogleFonts.outfit(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.logout_rounded, color: Colors.white),
                onPressed: () async {
                  await FirebaseAuth.instance.signOut();
                  if (mounted) Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
                },
              ),
            ],
          ),

          // Stats Cards
          SliverToBoxAdapter(
            child: _buildStatsSection(),
          ),

          // Quick Actions
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
              child: Text(
                "QUICK ACTIONS",
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey.shade600,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: _buildQuickActions(),
          ),

          // Recent Updates
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
              child: Text(
                "RECENT UPDATES",
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey.shade600,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: _buildRecentUpdates(),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FeeManagementScreen())),
        backgroundColor: const Color(0xFF0D47A1),
        icon: const Icon(Icons.add_rounded),
        label: Text("Add Payment", style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildStatsSection() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _db.collectionGroup('fees').where('status', isEqualTo: 'pending').snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Skeleton(height: 100, width: double.infinity, borderRadius: 20);
                }
                if (snap.hasError) {
                  debugPrint("Pending fees error: ${snap.error}");
                  return _statCard("Pending", "0", Icons.pending_actions_rounded, Colors.orange);
                }
                final count = snap.data?.docs.length ?? 0;
                return _statCard("Pending", count.toString(), Icons.pending_actions_rounded, Colors.orange);
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _db.collectionGroup('fees').where('status', isEqualTo: 'partial').snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Skeleton(height: 100, width: double.infinity, borderRadius: 20);
                }
                if (snap.hasError) {
                  debugPrint("Partial fees error: ${snap.error}");
                  return _statCard("Partial", "0", Icons.timelapse_rounded, Colors.amber);
                }
                final count = snap.data?.docs.length ?? 0;
                return _statCard("Partial", count.toString(), Icons.timelapse_rounded, Colors.amber);
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _db.collectionGroup('fees').where('status', isEqualTo: 'paid').snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Skeleton(height: 100, width: double.infinity, borderRadius: 20);
                }
                if (snap.hasError) {
                  debugPrint("Paid fees error: ${snap.error}");
                  return _statCard("Paid", "0", Icons.check_circle_rounded, Colors.green);
                }
                final count = snap.data?.docs.length ?? 0;
                return _statCard("Paid", count.toString(), Icons.check_circle_rounded, Colors.green);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.grey.shade800),
          ),
          Text(
            label,
            style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: _actionCard(
              "Manage Fees",
              Icons.payments_rounded,
              Colors.blue,
              () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FeeManagementScreen())),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _actionCard(
              "View Reports",
              Icons.bar_chart_rounded,
              Colors.purple,
              () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FeeReportsScreen())),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionCard(String label, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 12, offset: const Offset(0, 4)),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentUpdates() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: StreamBuilder<QuerySnapshot>(
        stream: _db.collectionGroup('fees').orderBy('updatedAt', descending: true).limit(5).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Column(children: List.generate(3, (_) => const SkeletonListTile()));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(30),
              child: Center(
                child: Text("No recent updates", style: GoogleFonts.outfit(color: Colors.grey.shade400)),
              ),
            );
          }

          return ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: snapshot.data!.docs.length,
            separatorBuilder: (_, __) => Divider(height: 1, color: Colors.grey.shade100),
            itemBuilder: (context, index) {
              final data = snapshot.data!.docs[index].data() as Map<String, dynamic>;
              final studentId = data['studentId'] ?? '';
              final status = data['status'] ?? 'pending';
              final updatedAt = (data['updatedAt'] as Timestamp?)?.toDate();
              final amount = (data['paidAmount'] ?? 0).toDouble();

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

              return FutureBuilder<DocumentSnapshot>(
                future: _db.collection('students').doc(studentId).get(),
                builder: (context, studentSnap) {
                  String studentName = "Loading...";
                  if (studentSnap.hasData && studentSnap.data!.exists) {
                    studentName = (studentSnap.data!.data() as Map<String, dynamic>)['name'] ?? 'Unknown';
                  }

                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: statusColor.withOpacity(0.1),
                      child: Icon(Icons.payment_rounded, color: statusColor, size: 20),
                    ),
                    title: Text(studentName, style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: Text(
                      "₹${NumberFormat('#,##,###').format(amount)} • ${status.toUpperCase()}",
                      style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600),
                    ),
                    trailing: Text(
                      updatedAt != null ? DateFormat('dd MMM').format(updatedAt) : '',
                      style: GoogleFonts.outfit(fontSize: 11, color: Colors.grey.shade500),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      child: Container(
        color: const Color(0xFF0D47A1),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 20),
              CircleAvatar(
                radius: 40,
                backgroundColor: Colors.white.withOpacity(0.2),
                child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 40),
              ),
              const SizedBox(height: 12),
              Text(
                _userName,
                style: GoogleFonts.outfit(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(
                "Payment Editor",
                style: GoogleFonts.outfit(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 30),
              _drawerItem(Icons.dashboard_rounded, "Dashboard", () => Navigator.pop(context)),
              _drawerItem(Icons.payments_rounded, "Manage Fees", () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const FeeManagementScreen()));
              }),
              _drawerItem(Icons.bar_chart_rounded, "Reports", () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const FeeReportsScreen()));
              }),
              _drawerItem(Icons.school_rounded, "Scholarship Settings", () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const ScholarshipSettingsScreen()));
              }),
              const Spacer(),
              _drawerItem(Icons.logout_rounded, "Logout", () async {
                await FirebaseAuth.instance.signOut();
                if (mounted) Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
              }),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _drawerItem(IconData icon, String label, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: Colors.white70),
      title: Text(label, style: GoogleFonts.outfit(color: Colors.white, fontSize: 15)),
      onTap: onTap,
    );
  }
}
