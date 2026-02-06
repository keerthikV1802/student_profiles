import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:new_app/services/log_audit.dart';

class EditStudentDetailsScreen extends StatefulWidget {
  final String studentId;
  final Map<String, dynamic> existingData;

  const EditStudentDetailsScreen({
    super.key,
    required this.studentId,
    required this.existingData,
  });

  @override
  State<EditStudentDetailsScreen> createState() => _EditStudentDetailsScreenState();
}

class _EditStudentDetailsScreenState extends State<EditStudentDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isSaving = false;

  // Personal Info Controllers
  late TextEditingController _nameController;
  late TextEditingController _registerNoController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _dobController;
  late TextEditingController _bloodGroupController;
  late TextEditingController _addressController;
  late TextEditingController _departmentController;
  late TextEditingController _programmeController;

  // Parent Info Controllers
  late TextEditingController _fatherNameController;
  late TextEditingController _fatherOccupationController;
  late TextEditingController _fatherPhoneController;
  late TextEditingController _motherNameController;
  late TextEditingController _motherOccupationController;
  late TextEditingController _motherPhoneController;
  late TextEditingController _annualIncomeFatherController;
  late TextEditingController _annualIncomeMotherController;

  // Education Controllers
  late TextEditingController _admissionYearController;
  late TextEditingController _tenthPercentController;
  late TextEditingController _twelfthPercentController;
  late TextEditingController _tenthSchoolController;
  late TextEditingController _twelfthSchoolController;

  @override
  void initState() {
    super.initState();
    final data = widget.existingData;
    
    // Personal Info
    _nameController = TextEditingController(text: data['name'] ?? "");
    _registerNoController = TextEditingController(text: data['registerNo'] ?? "");
    _emailController = TextEditingController(text: data['email'] ?? "");
    _phoneController = TextEditingController(text: data['phone'] ?? "");
    _dobController = TextEditingController(text: data['dob'] ?? "");
    _bloodGroupController = TextEditingController(text: data['bloodGroup'] ?? "");
    _addressController = TextEditingController(text: data['address'] ?? "");
    _departmentController = TextEditingController(text: data['department'] ?? "");
    _programmeController = TextEditingController(text: data['programme'] ?? "");

    // Parent Info
    _fatherNameController = TextEditingController(text: data['fatherName'] ?? "");
    _fatherOccupationController = TextEditingController(text: data['fatherOccupation'] ?? "");
    _fatherPhoneController = TextEditingController(text: data['fatherPhone'] ?? "");
    _motherNameController = TextEditingController(text: data['motherName'] ?? "");
    _motherOccupationController = TextEditingController(text: data['motherOccupation'] ?? "");
    _motherPhoneController = TextEditingController(text: data['motherPhone'] ?? "");
    _annualIncomeFatherController = TextEditingController(text: "${data['annualIncomeFather'] ?? ''}");
    _annualIncomeMotherController = TextEditingController(text: "${data['annualIncomeMother'] ?? ''}");

    // Education
    _admissionYearController = TextEditingController(text: "${data['admissionYear'] ?? ''}");
    _tenthPercentController = TextEditingController(text: "${data['tenthPercent'] ?? ''}");
    _twelfthPercentController = TextEditingController(text: "${data['twelfthPercent'] ?? ''}");
    _tenthSchoolController = TextEditingController(text: data['tenthSchool'] ?? "");
    _twelfthSchoolController = TextEditingController(text: data['twelfthSchool'] ?? "");
  }

  @override
  void dispose() {
    _nameController.dispose();
    _registerNoController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _dobController.dispose();
    _bloodGroupController.dispose();
    _addressController.dispose();
    _departmentController.dispose();
    _programmeController.dispose();
    _fatherNameController.dispose();
    _fatherOccupationController.dispose();
    _fatherPhoneController.dispose();
    _motherNameController.dispose();
    _motherOccupationController.dispose();
    _motherPhoneController.dispose();
    _annualIncomeFatherController.dispose();
    _annualIncomeMotherController.dispose();
    _admissionYearController.dispose();
    _tenthPercentController.dispose();
    _twelfthPercentController.dispose();
    _tenthSchoolController.dispose();
    _twelfthSchoolController.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill all required fields correctly"), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final updateData = {
        // Personal Info
        "name": _nameController.text.trim(),
        "registerNo": _registerNoController.text.trim(),
        "email": _emailController.text.trim(),
        "phone": _phoneController.text.trim(),
        "dob": _dobController.text.trim(),
        "bloodGroup": _bloodGroupController.text.trim().toUpperCase(),
        "address": _addressController.text.trim(),
        "department": _departmentController.text.trim().toUpperCase(), // Normalize to uppercase
        "programme": _programmeController.text.trim(),

        // Parent Info
        "fatherName": _fatherNameController.text.trim(),
        "fatherOccupation": _fatherOccupationController.text.trim(),
        "fatherPhone": _fatherPhoneController.text.trim(),
        "motherName": _motherNameController.text.trim(),
        "motherOccupation": _motherOccupationController.text.trim(),
        "motherPhone": _motherPhoneController.text.trim(),
        "annualIncomeFather": int.tryParse(_annualIncomeFatherController.text.trim()) ?? 0,
        "annualIncomeMother": int.tryParse(_annualIncomeMotherController.text.trim()) ?? 0,

        // Education
        "admissionYear": int.tryParse(_admissionYearController.text.trim()) ?? 0,
        "tenthPercent": double.tryParse(_tenthPercentController.text.trim()) ?? 0,
        "twelfthPercent": double.tryParse(_twelfthPercentController.text.trim()) ?? 0,
        "tenthSchool": _tenthSchoolController.text.trim(),
        "twelfthSchool": _twelfthSchoolController.text.trim(),
      };

      // Only update students collection - users collection is protected by rules
      await FirebaseFirestore.instance
          .collection("students")
          .doc(widget.studentId)
          .update(updateData);

      // Log the action
      await LogAuditService.logAudit(
        action: "updated student",
        targetName: "${_nameController.text.trim()} (${_departmentController.text.trim().toUpperCase()})",
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Student details updated successfully!"), backgroundColor: Colors.green),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Update failed: $e"), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text("Edit Student Details", style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.blueGrey.shade900,
        elevation: 0,
        actions: [
          TextButton.icon(
            onPressed: _isSaving ? null : _saveChanges,
            icon: _isSaving
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.save_rounded, size: 20),
            label: Text(_isSaving ? "Saving..." : "Save", style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Personal Information Section
            _buildSectionHeader("Personal Information", Icons.person_outline),
            _buildCard([
              _buildTextField(_nameController, "Full Name", Icons.badge_outlined, required: true),
              _buildTextField(_registerNoController, "Register Number", Icons.numbers, required: true),
              _buildTextField(_emailController, "Email", Icons.email_outlined),
              _buildTextField(_phoneController, "Phone", Icons.phone_outlined, keyboardType: TextInputType.phone),
              _buildTextField(_dobController, "Date of Birth", Icons.cake_outlined),
              _buildTextField(_bloodGroupController, "Blood Group", Icons.bloodtype_outlined),
              _buildTextField(_departmentController, "Department", Icons.business_outlined, required: true),
              _buildTextField(_programmeController, "Programme", Icons.school_outlined),
              _buildTextField(_addressController, "Address", Icons.home_outlined, maxLines: 2),
            ]),

            const SizedBox(height: 24),

            // Parent Information Section
            _buildSectionHeader("Parent/Guardian Information", Icons.family_restroom),
            _buildCard([
              _buildTextField(_fatherNameController, "Father's Name", Icons.person_outline),
              _buildTextField(_fatherOccupationController, "Father's Occupation", Icons.work_outline),
              _buildTextField(_fatherPhoneController, "Father's Phone", Icons.phone_outlined, keyboardType: TextInputType.phone),
              _buildTextField(_annualIncomeFatherController, "Father's Annual Income", Icons.currency_rupee, keyboardType: TextInputType.number),
              const Divider(height: 32),
              _buildTextField(_motherNameController, "Mother's Name", Icons.person_outline),
              _buildTextField(_motherOccupationController, "Mother's Occupation", Icons.work_outline),
              _buildTextField(_motherPhoneController, "Mother's Phone", Icons.phone_outlined, keyboardType: TextInputType.phone),
              _buildTextField(_annualIncomeMotherController, "Mother's Annual Income", Icons.currency_rupee, keyboardType: TextInputType.number),
            ]),

            const SizedBox(height: 24),

            // Education Section
            _buildSectionHeader("Education Background", Icons.school_outlined),
            _buildCard([
              _buildTextField(_admissionYearController, "Admission Year", Icons.calendar_today_outlined, keyboardType: TextInputType.number),
              _buildTextField(_tenthSchoolController, "10th School Name", Icons.school_outlined),
              _buildTextField(_tenthPercentController, "10th Percentage", Icons.percent, keyboardType: TextInputType.number),
              _buildTextField(_twelfthSchoolController, "12th School Name", Icons.school_outlined),
              _buildTextField(_twelfthPercentController, "12th Percentage", Icons.percent, keyboardType: TextInputType.number),
            ]),

            const SizedBox(height: 32),

            // Save Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _saveChanges,
                icon: _isSaving
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.save_rounded),
                label: Text(_isSaving ? "Saving..." : "Save All Changes", style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade700,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
              ),
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.blue.shade700),
          const SizedBox(width: 8),
          Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Colors.blueGrey.shade600,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool required = false,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        style: GoogleFonts.outfit(fontSize: 15),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: GoogleFonts.outfit(color: Colors.grey.shade600, fontSize: 14),
          prefixIcon: Icon(icon, color: Colors.blue.shade400, size: 20),
          filled: true,
          fillColor: Colors.grey.shade50,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Colors.blue.shade400, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Colors.redAccent),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
        validator: required ? (value) => value!.trim().isEmpty ? "Required" : null : null,
      ),
    );
  }
}
