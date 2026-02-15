import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/fee_model.dart';

class ScholarshipSettingsScreen extends StatefulWidget {
  const ScholarshipSettingsScreen({super.key});

  @override
  State<ScholarshipSettingsScreen> createState() => _ScholarshipSettingsScreenState();
}

class _ScholarshipSettingsScreenState extends State<ScholarshipSettingsScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final Map<String, TextEditingController> _controllers = {};
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    // Initialize controllers for each scholarship type
    for (var type in FeeRecord.scholarshipTypes) {
      _controllers[type] = TextEditingController();
    }
    _loadExistingAmounts();
  }

  Future<void> _loadExistingAmounts() async {
    try {
      final doc = await _db.collection('settings').doc('scholarship_amounts').get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        for (var type in FeeRecord.scholarshipTypes) {
          final amount = data[type.toLowerCase().replaceAll(' ', '_').replaceAll('.', '_').replaceAll('(', '').replaceAll(')', '').replaceAll('%', 'pct')];
          if (amount != null) {
            _controllers[type]?.text = amount.toString();
          }
        }
      }
    } catch (e) {
      debugPrint("Error loading scholarship amounts: $e");
    }
    if (mounted) setState(() => _isLoading = false);
  }

  String _getFirestoreKey(String scholarshipType) {
    // Convert scholarship type to safe Firestore key
    return scholarshipType.toLowerCase()
        .replaceAll(' ', '_')
        .replaceAll('.', '_')
        .replaceAll('(', '')
        .replaceAll(')', '')
        .replaceAll('%', 'pct');
  }

  Future<void> _saveAmounts() async {
    setState(() => _isSaving = true);
    
    try {
      final Map<String, dynamic> amounts = {};
      for (var type in FeeRecord.scholarshipTypes) {
        final key = _getFirestoreKey(type);
        amounts[key] = double.tryParse(_controllers[type]?.text ?? '0') ?? 0;
      }
      
      await _db.collection('settings').doc('scholarship_amounts').set(amounts);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Scholarship amounts saved!"), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
        );
      }
    }
    
    if (mounted) setState(() => _isSaving = false);
  }

  @override
  void dispose() {
    for (var controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text("Scholarship Settings", style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0D47A1),
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Info Card
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.blue.shade100),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline_rounded, color: Colors.blue.shade700),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          "Set default scholarship amounts. These will auto-fill when adding fee records.",
                          style: GoogleFonts.outfit(fontSize: 13, color: Colors.blue.shade800),
                        ),
                      ),
                    ],
                  ),
                ),

                // Scholarship List
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: FeeRecord.scholarshipTypes.length,
                    itemBuilder: (context, index) {
                      final type = FeeRecord.scholarshipTypes[index];
                      return _buildScholarshipCard(type);
                    },
                  ),
                ),

                // Save Button
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _saveAmounts,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0D47A1),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: _isSaving
                          ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : Text("Save Settings", style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildScholarshipCard(String type) {
    final isNone = type.toLowerCase() == 'none';
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          // Icon
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isNone ? Colors.grey.shade100 : Colors.purple.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isNone ? Icons.money_off_rounded : Icons.school_rounded,
              color: isNone ? Colors.grey : Colors.purple,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          
          // Label
          Expanded(
            flex: 2,
            child: Text(
              FeeRecord.getScholarshipLabel(type),
              style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 14),
            ),
          ),
          
          // Amount Field
          if (!isNone)
            SizedBox(
              width: 120,
              child: TextField(
                controller: _controllers[type],
                keyboardType: TextInputType.number,
                textAlign: TextAlign.right,
                style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                decoration: InputDecoration(
                  prefixText: "₹ ",
                  prefixStyle: GoogleFonts.outfit(color: Colors.grey.shade600),
                  hintText: "0",
                  hintStyle: GoogleFonts.outfit(color: Colors.grey.shade400),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: Colors.grey.shade200),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: Colors.grey.shade200),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
