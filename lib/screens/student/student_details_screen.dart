import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:intl/intl.dart';
import 'package:new_app/screens/edit_student_details_screen.dart';
import 'dart:typed_data';
import 'package:shared_preferences/shared_preferences.dart';
import '../../widgets/skeleton_loader.dart';
import '../../models/student_model.dart';

class StudentDetailsForm extends StatefulWidget {
  final String? studentId;
  const StudentDetailsForm({super.key,this.studentId});

  @override
  State<StudentDetailsForm> createState() => _StudentDetailsFormState();
}

class _StudentDetailsFormState extends State<StudentDetailsForm> with WidgetsBindingObserver {
  final _formKey = GlobalKey<FormState>();
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  


  // controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _registerNoController = TextEditingController();
  final TextEditingController _programmeController = TextEditingController();
  final TextEditingController _dobController = TextEditingController();
  final TextEditingController _bloodGroupController = TextEditingController();
  final TextEditingController _sexController = TextEditingController(); // New
  final TextEditingController _communityController = TextEditingController(); // New
  final TextEditingController _aadharController = TextEditingController(); // New
  
  final TextEditingController _fatherNameController = TextEditingController();
  final TextEditingController _fatherPhoneController = TextEditingController(); // New
  final TextEditingController _fatherEducationController = TextEditingController(); // New
  final TextEditingController _fatherOccupationController = TextEditingController(); // New
  final TextEditingController _annualIncomeFatherController = TextEditingController();

  final TextEditingController _motherNameController = TextEditingController();
  final TextEditingController _motherPhoneController = TextEditingController(); // New
  final TextEditingController _motherEducationController = TextEditingController(); // New
  final TextEditingController _motherOccupationController = TextEditingController(); // New
  final TextEditingController _annualIncomeMotherController = TextEditingController();

  final TextEditingController _guardianNameController = TextEditingController(); // New
  final TextEditingController _guardianPhoneController = TextEditingController(); // New
  final TextEditingController _guardianEducationController = TextEditingController(); // New
  final TextEditingController _guardianOccupationController = TextEditingController(); // New
  final TextEditingController _guardianIncomeController = TextEditingController(); // New

  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _departmentController = TextEditingController();
  final TextEditingController _batchController = TextEditingController(); // New
  final TextEditingController _currentYearController = TextEditingController(); // New

  // Education Controllers
  final TextEditingController _std10SchoolController = TextEditingController();
  final TextEditingController _std10BoardController = TextEditingController();
  final TextEditingController _std10YearController = TextEditingController();
  final TextEditingController _std10MarksController = TextEditingController();
  final TextEditingController _std10PlaceController = TextEditingController(); // New
  final TextEditingController _std10DivisionController = TextEditingController(); // New

  final TextEditingController _educationStreamController = TextEditingController(text: 'HSC'); // New
  final TextEditingController _std12SchoolController = TextEditingController();
  final TextEditingController _std12BoardController = TextEditingController();
  final TextEditingController _std12YearController = TextEditingController();
  final TextEditingController _std12PhysicsController = TextEditingController();
  final TextEditingController _std12ChemistryController = TextEditingController();
  final TextEditingController _std12MathsController = TextEditingController();
  final TextEditingController _std12TotalController = TextEditingController();
  final TextEditingController _std12CutoffController = TextEditingController();
  final TextEditingController _std12PlaceController = TextEditingController(); // New
  final TextEditingController _std12DivisionController = TextEditingController(); // New

  // Admission & Transport
  final TextEditingController _admissionTypeController = TextEditingController();
  final TextEditingController _admissionCategoryController = TextEditingController(); // New
  final TextEditingController _tneaRankController = TextEditingController(); // New
  final TextEditingController _communityRankController = TextEditingController(); // New
  final TextEditingController _scholarshipController = TextEditingController();
  final TextEditingController _accommodationController = TextEditingController();
  final TextEditingController _transportModeController = TextEditingController();
  final TextEditingController _vehicleNameController = TextEditingController(); // New
  final TextEditingController _vehicleNoController = TextEditingController();

  // Accomplishments
  final TextEditingController _academicAchievementsController = TextEditingController(); // New
  final TextEditingController _sportsAchievementsController = TextEditingController(); // New

  bool _isLoading = true;
  bool _hasData = false;
  Map<String, dynamic>? _studentData;
  bool isFaculty = false;

  String? _base64Image; // <-- store image as base64

  late final String targetUid;
  @override
void initState() {
  super.initState();
  WidgetsBinding.instance.addObserver(this); // Add lifecycle observer

  // check if logged-in user is faculty
  _checkRole();

  // decide whose profile to load
  final currentUid = FirebaseAuth.instance.currentUser!.uid;
  targetUid = widget.studentId ?? currentUid; // fallback to logged-in student

  // load student details
  _loadStudentDetails();
}

@override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      _saveDraft();
    }
  }


  Future<void> _loadStudentDetails() async {
    final doc = await _firestore.collection('students').doc(targetUid).get();
    if (doc.exists) {
      final data = doc.data()!;
      setState(() {
        _hasData = data['isProfileComplete'] ?? false;
        _studentData = data;
        _base64Image = data['photo'];
        _isLoading = false;

        // Helper to get non-null string
        String s(dynamic val) {
          if (val == null) return '';
          String str = val.toString();
          if (str == 'null') return '';
          return str;
        }

        // Pre-fill controllers
        _nameController.text = s(data['name']);
        _registerNoController.text = s(data['registerNo']);
        _programmeController.text = s(data['programme']);
        _dobController.text = s(data['dob']);
        _bloodGroupController.text = s(data['bloodGroup']);
        _sexController.text = s(data['sex']);
        _communityController.text = s(data['community']);
        _aadharController.text = s(data['aadharNumber']);

        _fatherNameController.text = s(data['fatherName']);
        _fatherPhoneController.text = s(data['fatherPhone']);
        _fatherEducationController.text = s(data['fatherEducation']);
        _fatherOccupationController.text = s(data['fatherOccupation']);
        _annualIncomeFatherController.text = (data['annualIncomeFather'] ?? 0).toString();

        _motherNameController.text = s(data['motherName']);
        _motherPhoneController.text = s(data['motherPhone']);
        _motherEducationController.text = s(data['motherEducation']);
        _motherOccupationController.text = s(data['motherOccupation']);
        _annualIncomeMotherController.text = (data['annualIncomeMother'] ?? 0).toString();

        _guardianNameController.text = s(data['guardianName']);
        _guardianPhoneController.text = s(data['guardianPhone']);
        _guardianEducationController.text = s(data['guardianEducation']);
        _guardianOccupationController.text = s(data['guardianOccupation']);
        _guardianIncomeController.text = (data['guardianIncome'] ?? 0).toString();

        _addressController.text = s(data['address']);
        _phoneController.text = s(data['phone']);
        _departmentController.text = s(data['department']);
        _batchController.text = s(data['batch']);
        
        // Calculate current year based on admissionYear
        if (data['admissionYear'] != null) {
          final int admissionYear = (data['admissionYear'] is int) ? data['admissionYear'] : int.tryParse(data['admissionYear'].toString()) ?? 0;
          final student = Student(
            uid: targetUid,
            name: '',
            registerNo: '',
            programme: '',
            dob: '',
            bloodGroup: '',
            fatherName: '',
            motherName: '',
            annualIncomeFather: 0,
            annualIncomeMother: 0,
            address: '',
            email: '',
            phone: '',
            department: '',
            admissionYear: admissionYear,
          );
          _currentYearController.text = student.currentYearString;
        }

        _std10SchoolController.text = s(data['std10School']);
        _std10BoardController.text = s(data['std10Board']);
        _std10YearController.text = (data['std10Year'] ?? 0).toString();
        _std10MarksController.text = (data['std10Marks'] ?? 0).toString();
        _std10PlaceController.text = s(data['std10Place']);
        _std10DivisionController.text = s(data['std10Division']);

        _educationStreamController.text = data['educationStream'] ?? 'HSC';
        _std12SchoolController.text = s(data['std12School']);
        _std12BoardController.text = s(data['std12Board']);
        _std12YearController.text = (data['std12Year'] ?? 0).toString();
        _std12PhysicsController.text = (data['std12Physics'] ?? 0).toString();
        _std12ChemistryController.text = (data['std12Chemistry'] ?? 0).toString();
        _std12MathsController.text = (data['std12Maths'] ?? 0).toString();
        _std12TotalController.text = (data['std12Total'] ?? 0).toDouble().toString();
        _std12CutoffController.text = (data['std12Cutoff'] ?? 0).toDouble().toString();
        _std12PlaceController.text = s(data['std12Place']);
        _std12DivisionController.text = s(data['std12Division']);

        _admissionTypeController.text = s(data['admissionType']);
        _admissionCategoryController.text = s(data['admissionCategory']);
        _tneaRankController.text = s(data['tneaRank']);
        _communityRankController.text = s(data['communityRank']);
        _scholarshipController.text = s(data['scholarship']);
        _accommodationController.text = s(data['accommodation']);
        _transportModeController.text = s(data['transportMode']);
        _vehicleNameController.text = s(data['vehicleName']);
        _vehicleNoController.text = s(data['vehicleNo']);

        _academicAchievementsController.text = s(data['academicAchievements']);
        _sportsAchievementsController.text = s(data['sportsAchievements']);
      });
    } else {
      setState(() {
        _hasData = false;
        _isLoading = false;
      });
      _loadDraft(); // Try loading draft if no online data
    }
  }
  Future<void> _checkRole() async {
  final uid = FirebaseAuth.instance.currentUser!.uid;
  final userDoc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
  if (userDoc.exists && (userDoc['role'] == 'faculty' || userDoc['role'] == 'admin')) {
    setState(() {
      isFaculty = true; // Both faculty and HOD can edit
    });
  }
}


  Uint8List? _decodePhoto(String? photo) {
    if (photo == null || photo.isEmpty) return null;
    try {
      String cleanBase64 = photo.contains(',') ? photo.split(',').last : photo;
      return base64Decode(cleanBase64.trim());
    } catch (e) {
      print("❌ Error decoding photo in Details Screen: $e");
      return null;
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
    );

    if (pickedFile != null) {
      final croppedFile = await ImageCropper().cropImage(
        sourcePath: pickedFile.path,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop Image',
            toolbarColor: Colors.blueAccent,
            toolbarWidgetColor: Colors.white,
            initAspectRatio: CropAspectRatioPreset.square,
            lockAspectRatio: true,
          ),
          IOSUiSettings(
            title: 'Crop Image',
          ),
        ],
        maxWidth: 512,
        maxHeight: 512,
        compressQuality: 50,
      );

      if (croppedFile != null) {
        final bytes = await File(croppedFile.path).readAsBytes();
        setState(() {
          _base64Image = base64Encode(bytes);
        });
      }
    }
  }

  void _viewPhoto(Uint8List? imageBytes) {
    if (imageBytes == null) return;
    showDialog(
      context: context,
      builder: (_) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.memory(imageBytes),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Close"),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitDetails() async {
    if (_base64Image == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select a profile photo")),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill all required fields correctly")),
      );
      return;
    }

    // Custom Validation: Parents OR Guardian
    bool hasParents = _fatherNameController.text.isNotEmpty && _motherNameController.text.isNotEmpty;
    bool hasGuardian = _guardianNameController.text.isNotEmpty;
    
    if (!hasParents && !hasGuardian) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please fill either Parents details (Father & Mother) OR Guardian details."),
          backgroundColor: Colors.orangeAccent,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final uid = _auth.currentUser?.uid;
    if (uid != null) {
      try {
        // Preserve existing admissionYear and batch if available
        final existingAdmissionYear = _studentData?['admissionYear'];
        final int admissionYear = (existingAdmissionYear is int) 
            ? existingAdmissionYear 
            : int.tryParse(existingAdmissionYear?.toString() ?? '') ?? DateTime.now().year;
        
        final String batch = _studentData?['batch'] ?? "$admissionYear-${admissionYear + 4}";
        final student = Student(
          uid: targetUid,
          name: _nameController.text.trim(),
          registerNo: _registerNoController.text.trim(),
          programme: _programmeController.text.trim(),
          dob: _dobController.text.trim(),
          bloodGroup: _bloodGroupController.text.trim(),
          fatherName: _fatherNameController.text.trim(),
          motherName: _motherNameController.text.trim(),
          annualIncomeFather: int.tryParse(_annualIncomeFatherController.text.trim()) ?? 0,
          annualIncomeMother: int.tryParse(_annualIncomeMotherController.text.trim()) ?? 0,
          address: _addressController.text.trim(),
          email: _auth.currentUser?.email ?? '',
          phone: _phoneController.text.trim(),
          department: _departmentController.text.trim(),
          admissionYear: admissionYear,
        );

        final studentMap = {
          "uid": targetUid,
          "name": _nameController.text.trim(),
          "registerNo": _registerNoController.text.trim(),
          "programme": _programmeController.text.trim(),
          "dob": _dobController.text.trim(),
          "bloodGroup": _bloodGroupController.text.trim(),
          "sex": _sexController.text.trim(),
          "community": _communityController.text.trim(),
          "aadharNumber": _aadharController.text.trim(),
          
          "fatherName": _fatherNameController.text.trim(),
          "fatherPhone": _fatherPhoneController.text.trim(),
          "fatherEducation": _fatherEducationController.text.trim(),
          "fatherOccupation": _fatherOccupationController.text.trim(),
          "annualIncomeFather": int.tryParse(_annualIncomeFatherController.text.trim()) ?? 0,

          "motherName": _motherNameController.text.trim(),
          "motherPhone": _motherPhoneController.text.trim(),
          "motherEducation": _motherEducationController.text.trim(),
          "motherOccupation": _motherOccupationController.text.trim(),
          "annualIncomeMother": int.tryParse(_annualIncomeMotherController.text.trim()) ?? 0,

          "guardianName": _guardianNameController.text.trim(),
          "guardianPhone": _guardianPhoneController.text.trim(),
          "guardianEducation": _guardianEducationController.text.trim(),
          "guardianOccupation": _guardianOccupationController.text.trim(),
          "guardianIncome": int.tryParse(_guardianIncomeController.text.trim()) ?? 0,

          "address": _addressController.text.trim(),
          "email": _auth.currentUser?.email ?? '',
          "phone": _phoneController.text.trim(),
          "photo": _base64Image ?? '', 
          "department": _departmentController.text.trim(),
          "admissionYear": admissionYear,
          "batch": batch,
          "currentYear": student.currentYearString,

          "std10School": _std10SchoolController.text.trim(),
          "std10Board": _std10BoardController.text.trim(),
          "std10Place": _std10PlaceController.text.trim(),
          "std10Division": _std10DivisionController.text.trim(),
          "std10Year": int.tryParse(_std10YearController.text.trim()) ?? 0,
          "std10Marks": double.tryParse(_std10MarksController.text.trim()) ?? 0.0,

          "educationStream": _educationStreamController.text,
          "std12School": _std12SchoolController.text.trim(),
          "std12Board": _std12BoardController.text.trim(),
          "std12Year": int.tryParse(_std12YearController.text.trim()) ?? 0,
          "std12Physics": double.tryParse(_std12PhysicsController.text.trim()) ?? 0.0,
          "std12Chemistry": double.tryParse(_std12ChemistryController.text.trim()) ?? 0.0,
          "std12Maths": double.tryParse(_std12MathsController.text.trim()) ?? 0.0,
          "std12Total": double.tryParse(_std12TotalController.text.trim()) ?? 0.0,
          "std12Cutoff": double.tryParse(_std12CutoffController.text.trim()) ?? 0.0,
          "std12Place": _std12PlaceController.text.trim(),
          "std12Division": _std12DivisionController.text.trim(),

          "admissionType": _admissionTypeController.text.trim(),
          "admissionCategory": _admissionCategoryController.text.trim(),
          "tneaRank": _tneaRankController.text.trim(),
          "communityRank": _communityRankController.text.trim(),
          "scholarship": _scholarshipController.text.trim(),
          "accommodation": _accommodationController.text.trim(),
          "transportMode": _transportModeController.text.trim(),
          "vehicleName": _vehicleNameController.text.trim(),
          "vehicleNo": _vehicleNoController.text.trim(),
          "sportsAchievements": _sportsAchievementsController.text.trim(),
          "isProfileComplete": true,
        };

        // Use update instead of set to avoid PERMISSION_DENIED on restricted fields (like role)
        // and to preserve fields like createdAt
        await _firestore.collection('students').doc(targetUid).update(studentMap);
        
        // Sync with users collection
        await _firestore.collection('users').doc(targetUid).update(studentMap);

          
          await _clearDraft(); // Clear draft on success

          setState(() {
            _hasData = true;
            _studentData = studentMap;
            _isLoading = false;
          });

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Details saved successfully")),
          );
        } catch (e) {
          setState(() {
            _isLoading = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Error saving details: $e")),
          );
        }
        if (widget.studentId != null) {
          Navigator.pop(context, true);
        }
      }
    }


  // --- Draft Logic ---
  Future<void> _saveDraft() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    final draftMap = {
      "name": _nameController.text,
      "registerNo": _registerNoController.text,
      "programme": _programmeController.text,
      "department": _departmentController.text,
      "dob": _dobController.text,
      "sex": _sexController.text,
      "community": _communityController.text,
      "bloodGroup": _bloodGroupController.text,
      "aadharNumber": _aadharController.text,
      "phone": _phoneController.text,
      "address": _addressController.text,
      
      "fatherName": _fatherNameController.text,
      "fatherPhone": _fatherPhoneController.text,
      "fatherEducation": _fatherEducationController.text,
      "fatherOccupation": _fatherOccupationController.text,
      "annualIncomeFather": _annualIncomeFatherController.text,
      
      "motherName": _motherNameController.text,
      "motherPhone": _motherPhoneController.text,
      "motherEducation": _motherEducationController.text,
      "motherOccupation": _motherOccupationController.text,
      "annualIncomeMother": _annualIncomeMotherController.text,
      
      "guardianName": _guardianNameController.text,
      "guardianPhone": _guardianPhoneController.text,
      "guardianEducation": _guardianEducationController.text,
      "guardianOccupation": _guardianOccupationController.text,
      "guardianIncome": _guardianIncomeController.text,
      
      "std10School": _std10SchoolController.text,
      "std10Place": _std10PlaceController.text,
      "std10Division": _std10DivisionController.text,
      "std10Board": _std10BoardController.text,
      "std10Year": _std10YearController.text,
      "std10Marks": _std10MarksController.text,
      
      "educationStream": _educationStreamController.text,
      "std12School": _std12SchoolController.text,
      "std12Place": _std12PlaceController.text,
      "std12Division": _std12DivisionController.text,
      "std12Board": _std12BoardController.text,
      "std12Year": _std12YearController.text,
      "std12Physics": _std12PhysicsController.text,
      "std12Chemistry": _std12ChemistryController.text,
      "std12Maths": _std12MathsController.text,
      "std12Total": _std12TotalController.text,
      "std12Cutoff": _std12CutoffController.text,
      
      "admissionType": _admissionTypeController.text,
      "admissionCategory": _admissionCategoryController.text,
      "tneaRank": _tneaRankController.text,
      "communityRank": _communityRankController.text,
      "scholarship": _scholarshipController.text,
      "accommodation": _accommodationController.text,
      "transportMode": _transportModeController.text,
      "vehicleName": _vehicleNameController.text,
      "vehicleNo": _vehicleNoController.text,
      
      "academicAchievements": _academicAchievementsController.text,
      "sportsAchievements": _sportsAchievementsController.text,
    };

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('student_draft_$uid', jsonEncode(draftMap));
    // debugPrint("Draft Saved"); 
  }

  Future<void> _loadDraft() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    final prefs = await SharedPreferences.getInstance();
    final draftString = prefs.getString('student_draft_$uid');
    
    if (draftString != null && mounted) {
      final data = jsonDecode(draftString) as Map<String, dynamic>;
      
      // Only load if fields are empty? Or just overwrite? 
      // User intent: "once close... fields lose... save draft".
      // So we should restore.
      setState(() {
         if (_nameController.text.isEmpty) _nameController.text = data['name'] ?? '';
         if (_registerNoController.text.isEmpty) _registerNoController.text = data['registerNo'] ?? '';
         if (_programmeController.text.isEmpty) _programmeController.text = data['programme'] ?? '';
         if (_departmentController.text.isEmpty) _departmentController.text = data['department'] ?? '';
         if (_dobController.text.isEmpty) _dobController.text = data['dob'] ?? '';
         if (_sexController.text.isEmpty) _sexController.text = data['sex'] ?? '';
         if (_communityController.text.isEmpty) _communityController.text = data['community'] ?? '';
         if (_bloodGroupController.text.isEmpty) _bloodGroupController.text = data['bloodGroup'] ?? '';
         if (_aadharController.text.isEmpty) _aadharController.text = data['aadharNumber'] ?? '';
         if (_phoneController.text.isEmpty) _phoneController.text = data['phone'] ?? '';
         if (_addressController.text.isEmpty) _addressController.text = data['address'] ?? '';
         
         if (_fatherNameController.text.isEmpty) _fatherNameController.text = data['fatherName'] ?? '';
         if (_fatherPhoneController.text.isEmpty) _fatherPhoneController.text = data['fatherPhone'] ?? '';
         if (_fatherEducationController.text.isEmpty) _fatherEducationController.text = data['fatherEducation'] ?? '';
         if (_fatherOccupationController.text.isEmpty) _fatherOccupationController.text = data['fatherOccupation'] ?? '';
         if (_annualIncomeFatherController.text.isEmpty) _annualIncomeFatherController.text = data['annualIncomeFather'] ?? '';
         
         if (_motherNameController.text.isEmpty) _motherNameController.text = data['motherName'] ?? '';
         if (_motherPhoneController.text.isEmpty) _motherPhoneController.text = data['motherPhone'] ?? '';
         if (_motherEducationController.text.isEmpty) _motherEducationController.text = data['motherEducation'] ?? '';
         if (_motherOccupationController.text.isEmpty) _motherOccupationController.text = data['motherOccupation'] ?? '';
         if (_annualIncomeMotherController.text.isEmpty) _annualIncomeMotherController.text = data['annualIncomeMother'] ?? '';
         
         if (_guardianNameController.text.isEmpty) _guardianNameController.text = data['guardianName'] ?? '';
         if (_guardianPhoneController.text.isEmpty) _guardianPhoneController.text = data['guardianPhone'] ?? '';
         if (_guardianEducationController.text.isEmpty) _guardianEducationController.text = data['guardianEducation'] ?? '';
         if (_guardianOccupationController.text.isEmpty) _guardianOccupationController.text = data['guardianOccupation'] ?? '';
         if (_guardianIncomeController.text.isEmpty) _guardianIncomeController.text = data['guardianIncome'] ?? '';

         if (_std10SchoolController.text.isEmpty) _std10SchoolController.text = data['std10School'] ?? '';
         if (_std10PlaceController.text.isEmpty) _std10PlaceController.text = data['std10Place'] ?? '';
         if (_std10DivisionController.text.isEmpty) _std10DivisionController.text = data['std10Division'] ?? '';
         if (_std10BoardController.text.isEmpty) _std10BoardController.text = data['std10Board'] ?? '';
         if (_std10YearController.text.isEmpty) _std10YearController.text = data['std10Year'] ?? '';
         if (_std10MarksController.text.isEmpty) _std10MarksController.text = data['std10Marks'] ?? '';

         if (_educationStreamController.text.isEmpty || _educationStreamController.text == 'HSC') _educationStreamController.text = data['educationStream'] ?? 'HSC';
         if (_std12SchoolController.text.isEmpty) _std12SchoolController.text = data['std12School'] ?? '';
         if (_std12PlaceController.text.isEmpty) _std12PlaceController.text = data['std12Place'] ?? '';
         if (_std12DivisionController.text.isEmpty) _std12DivisionController.text = data['std12Division'] ?? '';
         if (_std12BoardController.text.isEmpty) _std12BoardController.text = data['std12Board'] ?? '';
         if (_std12YearController.text.isEmpty) _std12YearController.text = data['std12Year'] ?? '';
         if (_std12PhysicsController.text.isEmpty) _std12PhysicsController.text = data['std12Physics'] ?? '';
         if (_std12ChemistryController.text.isEmpty) _std12ChemistryController.text = data['std12Chemistry'] ?? '';
         if (_std12MathsController.text.isEmpty) _std12MathsController.text = data['std12Maths'] ?? '';
         if (_std12TotalController.text.isEmpty) _std12TotalController.text = data['std12Total'] ?? '';
         if (_std12CutoffController.text.isEmpty) _std12CutoffController.text = data['std12Cutoff'] ?? '';

         if (_admissionTypeController.text.isEmpty) _admissionTypeController.text = data['admissionType'] ?? '';
         if (_admissionCategoryController.text.isEmpty) _admissionCategoryController.text = data['admissionCategory'] ?? '';
         if (_tneaRankController.text.isEmpty) _tneaRankController.text = data['tneaRank'] ?? '';
         if (_communityRankController.text.isEmpty) _communityRankController.text = data['communityRank'] ?? '';
         if (_scholarshipController.text.isEmpty) _scholarshipController.text = data['scholarship'] ?? '';
         if (_accommodationController.text.isEmpty) _accommodationController.text = data['accommodation'] ?? '';
         if (_transportModeController.text.isEmpty) _transportModeController.text = data['transportMode'] ?? '';
         if (_vehicleNameController.text.isEmpty) _vehicleNameController.text = data['vehicleName'] ?? '';
         if (_vehicleNoController.text.isEmpty) _vehicleNoController.text = data['vehicleNo'] ?? '';

         if (_academicAchievementsController.text.isEmpty) _academicAchievementsController.text = data['academicAchievements'] ?? '';
         if (_sportsAchievementsController.text.isEmpty) _sportsAchievementsController.text = data['sportsAchievements'] ?? '';
      });
      
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Draft saved locally has been restored.")));
    }
  }

  Future<void> _clearDraft() async {
    final uid = _auth.currentUser?.uid;
    if (uid != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('student_draft_$uid');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _saveDraft();
    
    _dobController.dispose();
    _bloodGroupController.dispose();
    _sexController.dispose();
    _communityController.dispose();
    _aadharController.dispose();
    _fatherNameController.dispose();
    _fatherPhoneController.dispose();
    _fatherEducationController.dispose();
    _fatherOccupationController.dispose();
    _annualIncomeFatherController.dispose();
    _motherNameController.dispose();
    _motherPhoneController.dispose();
    _motherEducationController.dispose();
    _motherOccupationController.dispose();
    _annualIncomeMotherController.dispose();
    _guardianNameController.dispose();
    _guardianPhoneController.dispose();
    _guardianEducationController.dispose();
    _guardianOccupationController.dispose();
    _guardianIncomeController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _departmentController.dispose();
    _batchController.dispose();
    _currentYearController.dispose();
    _std10SchoolController.dispose();
    _std10BoardController.dispose();
    _std10YearController.dispose();
    _std10MarksController.dispose();
    _std10PlaceController.dispose();
    _std10DivisionController.dispose();
    _educationStreamController.dispose();
    _std12SchoolController.dispose();
    _std12BoardController.dispose();
    _std12YearController.dispose();
    _std12PhysicsController.dispose();
    _std12ChemistryController.dispose();
    _std12MathsController.dispose();
    _std12TotalController.dispose();
    _std12CutoffController.dispose();
    _std12PlaceController.dispose();
    _std12DivisionController.dispose();
    _admissionTypeController.dispose();
    _admissionCategoryController.dispose();
    _tneaRankController.dispose();
    _communityRankController.dispose();
    _scholarshipController.dispose();
    _accommodationController.dispose();
    _transportModeController.dispose();
    _vehicleNameController.dispose();
    _vehicleNoController.dispose();
    _academicAchievementsController.dispose();
    _sportsAchievementsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return _buildSkeletonLoader();
    }

    return PopScope(
      canPop: true,
      onPopInvoked: (didPop) async {
        if (didPop) {
           await _saveDraft();
        }
      },
      child: Scaffold(
      backgroundColor: const Color(0xFFFFFDF5),
      appBar: AppBar(
        title: Text("Student Personal Details", style: GoogleFonts.outfit(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 20)),
        backgroundColor: const Color(0xFFFFEB3B),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
        
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF8E1), Color(0xFFFFFDF5)],
            stops: [0.0, 0.3],
          ),
        ),
        child: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: _hasData
            ? _buildReadOnlyDetails() // We will update this next
            : Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // --- Photo & Personal Column ---
                    _buildSectionHeader("Personal Column"),
                    Center(
                      child: Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          GestureDetector(
                            onTap: () => _viewPhoto(_decodePhoto(_base64Image)),
                            child: CircleAvatar(
                              radius: 60,
                              backgroundColor: Colors.grey[200],
                              foregroundImage: _decodePhoto(_base64Image) != null
                                  ? MemoryImage(_decodePhoto(_base64Image)!)
                                  : null,
                              child: _decodePhoto(_base64Image) == null
                                  ? const Icon(Icons.person, size: 60, color: Colors.grey)
                                  : null,
                            ),
                          ),
                          GestureDetector(
                            onTap: _pickImage,
                            child: Container(
                              margin: const EdgeInsets.all(4),
                              padding: const EdgeInsets.all(8),
                              decoration: const BoxDecoration(
                                color: Colors.blueAccent,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_base64Image == null)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.only(top: 8.0),
                          child: Text("Photo Required", style: TextStyle(color: Colors.red, fontSize: 12)),
                        ),
                      ),
                    const SizedBox(height: 16),
                    _buildTextField(_nameController, "Name of the Student"),
                    _buildTextField(_registerNoController, "Register Number"),
                    Row(
                      children: [
                        Expanded(child: _buildDropdownField(_programmeController, "Program", ["B.E", "B.Tech", "MBA", "M.E"])),
                        const SizedBox(width: 10),
                        Expanded(child: _buildTextField(_departmentController, "Branch/Dept")),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(child: _buildTextField(_batchController, "Batch", isRequired: false, readOnly: true)),
                        const SizedBox(width: 10),
                        Expanded(child: _buildTextField(_currentYearController, "Current Year", isRequired: false, readOnly: true)),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(child: _buildDateField(_dobController, "Date of Birth")),
                        const SizedBox(width: 10),
                        Expanded(child: _buildDropdownField(_sexController, "Sex", ["Male", "Female", "Other"])),
                      ],
                    ),
                    _buildDropdownField(_communityController, "Community", ["OC", "BCM", "BC", "MBC", "SC", "ST", "SCA"]),
                    Row(
                      children: [
                        Expanded(child: _buildDropdownField(_bloodGroupController, "Blood Group", ["A+", "A-", "B+", "B-", "AB+", "AB-", "O+", "O-"])),
                        const SizedBox(width: 10),
                        Expanded(child: _buildTextField(_aadharController, "Aadhar Number")),
                      ],
                    ),
                    _buildTextField(_phoneController, "Phone Number"),
                    _buildTextField(_addressController, "Address for Communication", maxLines: 3),

                    const SizedBox(height: 24),

                    // --- Parents / Guardian ---
                    // --- Parents / Guardian ---
                    _buildSectionHeader("Parents / Guardian Details"),
                    _buildParentRow("Father", _fatherNameController, _fatherPhoneController, _fatherEducationController, _fatherOccupationController, _annualIncomeFatherController, isRequired: false),
                    const Divider(),
                    _buildParentRow("Mother", _motherNameController, _motherPhoneController, _motherEducationController, _motherOccupationController, _annualIncomeMotherController, isRequired: false),
                    const Divider(),
                    _buildParentRow("Guardian", _guardianNameController, _guardianPhoneController, _guardianEducationController, _guardianOccupationController, _guardianIncomeController, isGuardian: true, isRequired: false),

                    const SizedBox(height: 24),

                    // --- Education ---
                    _buildSectionHeader("Education Details"),
                    const Text("Standard X", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blueGrey)),
                    _buildTextField(_std10SchoolController, "School Name"),
                    Row(
                      children: [
                        Expanded(child: _buildTextField(_std10PlaceController, "Place / District")),
                        const SizedBox(width: 10),
                        Expanded(child: _buildTextField(_std10DivisionController, "Division")),
                      ],
                    ),
                    Row(children: [
                      Expanded(child: _buildTextField(_std10BoardController, "Board")),
                      const SizedBox(width: 10),
                      Expanded(child: _buildTextField(_std10YearController, "Year", isNumber: true)),
                      const SizedBox(width: 10),
                      Expanded(child: _buildTextField(_std10MarksController, "Marks/Grade", isNumber: true)),
                    ]),
                    const SizedBox(height: 16),
                    
                    // HSC / Diploma Selection
                    _buildDropdownField(_educationStreamController, "Education System", ["HSC", "Diploma"]),
                    const SizedBox(height: 8),

                    Text(_educationStreamController.text == "Diploma" ? "Diploma Details" : "Standard XII Details", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blueGrey)),
                    _buildTextField(_std12SchoolController, "School/Institution Name"),
                    Row(
                      children: [
                        Expanded(child: _buildTextField(_std12PlaceController, "Place / District")),
                        const SizedBox(width: 10),
                        Expanded(child: _buildTextField(_std12DivisionController, "Division")),
                      ],
                    ),
                    Row(children: [
                      Expanded(child: _buildTextField(_std12BoardController, "Board")),
                      const SizedBox(width: 10),
                      Expanded(child: _buildTextField(_std12YearController, "Year", isNumber: true)),
                    ]),
                    const SizedBox(height: 8),
                    if (_educationStreamController.text == "HSC")
                      Row(children: [
                        Expanded(child: _buildTextField(_std12PhysicsController, "Physics", isNumber: true)),
                        const SizedBox(width: 10),
                        Expanded(child: _buildTextField(_std12ChemistryController, "Chemistry", isNumber: true)),
                        const SizedBox(width: 10),
                        Expanded(child: _buildTextField(_std12MathsController, "Maths", isNumber: true)),
                      ]),
                    Row(children: [
                      Expanded(child: _buildTextField(_std12TotalController, "Total Marks", isNumber: true)),
                      const SizedBox(width: 10),
                      Expanded(child: _buildTextField(_std12CutoffController, "Cutoff", isNumber: true)),
                    ]),

                    const SizedBox(height: 24),

                    // --- Admission & Other ---
                    _buildSectionHeader("Admission & Transport"),
                    Row(
                      children: [
                        Expanded(child: _buildDropdownField(_admissionTypeController, "Admission Type", ["DOTE", "Management"])),
                        const SizedBox(width: 10),
                        Expanded(child: _buildDropdownField(_admissionCategoryController, "Category", ["Regular", "Lateral Entry"])),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(child: _buildTextField(_tneaRankController, "TNEA Rank")),
                        const SizedBox(width: 10),
                        Expanded(child: _buildTextField(_communityRankController, "Community Rank")),
                      ],
                    ),
                    _buildDropdownField(_scholarshipController, "Scholarship", ["G.S(7.5%)", "FG", "PMSS", "BC", "MBC", "Pudhumai Penn", "None"]),
                    _buildDropdownField(_accommodationController, "Accommodation", ["Day Scholar", "Hostel"]),
                    _buildDropdownField(_transportModeController, "Mode", ["College Bus", "Train", "Bus", "Own Vehicle"]),
                    Row(children: [
                      Expanded(child: _buildTextField(_vehicleNameController, "Vehicle Name", isRequired: false)),
                      const SizedBox(width: 10),
                      Expanded(child: _buildTextField(_vehicleNoController, "Vehicle/Reg Number", isRequired: false)),
                    ]),

                    const SizedBox(height: 24),
                    _buildSectionHeader("Accomplishments @ School"),
                    const Text("Academic Accomplishments (List 1-5)", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blueGrey)),
                    _buildTextField(_academicAchievementsController, "Enter Academic Achievements...", maxLines: 5, isRequired: false),
                    const SizedBox(height: 12),
                    const Text("Sports Accomplishments @ School", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blueGrey)),
                    _buildTextField(_sportsAchievementsController, "Enter Sports Achievements...", maxLines: 3, isRequired: false),

                    const SizedBox(height: 30),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor: const Color(0xFFF9A825),
                          foregroundColor: Colors.black87,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: _submitDetails,
                        child: Text("Save Student Details", style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w600)),
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
      ),
      ),
    ));
  }

  Widget _buildSectionHeader(String title) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: Colors.amber.withOpacity(0.1), blurRadius: 12, offset: const Offset(0, 3), spreadRadius: 1),
        ],
        border: Border.all(color: const Color(0xFFFFEB3B).withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8E1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.folder_open_rounded, size: 18, color: Colors.amber.shade800),
          ),
          const SizedBox(width: 10),
          Text(
            title.toUpperCase(),
            style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.amber.shade900, letterSpacing: 1.2),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, {bool isNumber = false, int maxLines = 1, bool isRequired = true, bool readOnly = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        readOnly: readOnly,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: GoogleFonts.outfit(fontSize: 13, color: Colors.grey.shade600),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFF9A825), width: 2)),
          filled: true,
          fillColor: readOnly ? Colors.grey[100] : const Color(0xFFFFFDF5),
        ),
        style: GoogleFonts.outfit(fontSize: 14),
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        validator: (value) => (isRequired && (value == null || value.isEmpty)) ? "Required" : null,
      ),
    );
  }

  Widget _buildDropdownField(TextEditingController controller, String label, List<String> items) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: DropdownButtonFormField<String>(
        value: controller.text.isNotEmpty && items.contains(controller.text) ? controller.text : null,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: GoogleFonts.outfit(fontSize: 13, color: Colors.grey.shade600),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFF9A825), width: 2)),
          filled: true,
          fillColor: const Color(0xFFFFFDF5),
        ),
        style: GoogleFonts.outfit(fontSize: 14, color: Colors.black87),
        items: items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
        onChanged: (value) {
          if (value != null) {
            setState(() {
              controller.text = value;
            });
          }
        },
        validator: (value) => (value == null || value.isEmpty) ? "Required" : null,
      ),
    );
  }

  Widget _buildDateField(TextEditingController controller, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: TextFormField(
        controller: controller,
        readOnly: true,
        onTap: () => _selectDate(context, controller),
        decoration: InputDecoration(
          labelText: label,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          border: const OutlineInputBorder(),
          suffixIcon: const Icon(Icons.calendar_today, size: 20, color: Colors.grey),
        ),
        validator: (value) => value!.isEmpty ? "Required" : null,
      ),
    );
  }

  Future<void> _selectDate(BuildContext context, TextEditingController controller) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1990),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        controller.text = DateFormat('dd/MM/yyyy').format(picked);
      });
    }
  }
  
  Widget _buildParentRow(String role, TextEditingController name, TextEditingController phone, TextEditingController edu, TextEditingController job, TextEditingController income, {bool isGuardian = false, bool isRequired = true}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(role, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.blueGrey)),
        const SizedBox(height: 8),
        _buildTextField(name, "Name", isRequired: isRequired),
        Row(
          children: [
            Expanded(child: _buildTextField(phone, "Phone", isNumber: true, isRequired: isRequired)),
            const SizedBox(width: 10),
            Expanded(child: _buildTextField(edu, "Education", isRequired: isRequired)),
          ],
        ),
        Row(
          children: [
            Expanded(child: _buildTextField(job, "Occupation", isRequired: isRequired)),
            const SizedBox(width: 10),
            Expanded(child: _buildTextField(income, "Annual Income", isNumber: true, isRequired: isRequired)),
          ],
        ),
      ],
    );
  }

  Widget _buildReadOnlyDetails() {
    final data = _studentData!;
    final admissionYear = data['admissionYear'] ?? DateTime.now().year;
    final currentYear = DateTime.now().year - admissionYear + 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Center(
          child: Column(
            children: [
              GestureDetector(
                onTap: () => _viewPhoto(_decodePhoto(data['photo'])),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: Colors.black12, blurRadius: 10, spreadRadius: 2)
                    ],
                  ),
                  child: CircleAvatar(
                    radius: 60,
                    backgroundColor: Colors.blueAccent.withOpacity(0.1),
                    foregroundImage: _decodePhoto(data['photo']) != null
                        ? MemoryImage(_decodePhoto(data['photo'])!)
                        : null,
                    child: _decodePhoto(data['photo']) == null
                        ? const Icon(Icons.person, size: 60, color: Colors.blueAccent)
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                "${data['name'] ?? 'Incomplete Profile'}",
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              Text(
                "${data['registerNo'] ?? '-'} | ${data['department'] ?? '-'}",
                style: const TextStyle(color: Colors.grey, fontSize: 16),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        _buildSectionHeader("Personal Details"),
        _buildDetailRow("DOB", (data['dob'] != null && data['sex'] != null) ? "${data['dob']} (${data['sex']})" : null),
        _buildDetailRow("Community", data['community']),
        _buildDetailRow("Blood Group", data['bloodGroup']),
        _buildDetailRow("Aadhar", data['aadharNumber']),
        _buildDetailRow("Phone", data['phone']),
        _buildDetailRow("Email", data['email']),
        _buildDetailRow("Address", data['address']),
        _buildDetailRow("Batch", data['batch']),
        _buildDetailRow("Current Year", _currentYearController.text), // Use the calculated one from controller

        const SizedBox(height: 24),
        _buildSectionHeader("Parent / Guardian"),
        _buildDetailRow("Father", (data['fatherName'] != null && data['fatherName'] != 'null' || data['fatherOccupation'] != null && data['fatherOccupation'] != 'null') ? "${data['fatherName'] ?? '-'} (${data['fatherOccupation'] ?? '-'})" : null),
        _buildDetailRow("   Phone", data['fatherPhone']),
        const SizedBox(height: 8),
        _buildDetailRow("Mother", (data['motherName'] != null && data['motherName'] != 'null' || data['motherOccupation'] != null && data['motherOccupation'] != 'null') ? "${data['motherName'] ?? '-'} (${data['motherOccupation'] ?? '-'})" : null),
        _buildDetailRow("   Phone", data['motherPhone']),
        if (data['guardianName'] != null && data['guardianName'] != '' && data['guardianName'] != 'null') ...[
          const SizedBox(height: 8),
          _buildDetailRow("Guardian", "${data['guardianName']} (${data['guardianOccupation'] ?? '-'})"),
          _buildDetailRow("   Phone", data['guardianPhone']),
        ],

        const SizedBox(height: 24),
        _buildSectionHeader("Education"),
        const Text("Standard X", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blueGrey)),
        _buildDetailRow("School", data['std10School']),
        _buildDetailRow("Place/Div", (data['std10Place'] != null || data['std10Division'] != null) ? "${data['std10Place'] ?? '-'} / ${data['std10Division'] ?? '-'}" : null),
        _buildDetailRow("Board/Year", (data['std10Board'] != null || data['std10Year'] != null) ? "${data['std10Board'] ?? '-'} / ${data['std10Year'] ?? '-'}" : null),
        _buildDetailRow("Marks", data['std10Marks']?.toString()),
        const SizedBox(height: 12),
        Text(data['educationStream'] == "Diploma" ? "Diploma" : "Standard XII", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blueGrey)),
        _buildDetailRow("School", data['std12School']),
        _buildDetailRow("Place/Div", (data['std12Place'] != null || data['std12Division'] != null) ? "${data['std12Place'] ?? '-'} / ${data['std12Division'] ?? '-'}" : null),
        _buildDetailRow("Board/Year", (data['std12Board'] != null || data['std12Year'] != null) ? "${data['std12Board'] ?? '-'} / ${data['std12Year'] ?? '-'}" : null),
        if (data['educationStream'] == "HSC")
          _buildDetailRow("PCM Marks", (data['std12Physics'] != null || data['std12Chemistry'] != null || data['std12Maths'] != null) ? "P:${data['std12Physics'] ?? '-'} C:${data['std12Chemistry'] ?? '-'} M:${data['std12Maths'] ?? '-'}" : null),
        _buildDetailRow("Total/Cutoff", (data['std12Total'] != null || data['std12Cutoff'] != null) ? "${data['std12Total'] ?? '-'} / ${data['std12Cutoff'] ?? '-'}" : null),

        const SizedBox(height: 24),
        _buildSectionHeader("Admission"),
        _buildDetailRow("Type/Cat", (data['admissionType'] != null || data['admissionCategory'] != null) ? "${data['admissionType'] ?? '-'} / ${data['admissionCategory'] ?? '-'}" : null),
        _buildDetailRow("Rank", (data['tneaRank'] != null || data['communityRank'] != null) ? "TNEA: ${data['tneaRank'] ?? '-'} | Comm: ${data['communityRank'] ?? '-'}" : null),
        _buildDetailRow("Scholarship", data['scholarship']),
        _buildDetailRow("Accommodation", data['accommodation']),
        _buildDetailRow("Transport", (data['transportMode'] != null) ? "${data['transportMode']} (${data['vehicleName'] ?? '-'} / ${data['vehicleNo'] ?? '-'})" : null),

        if ((data['academicAchievements'] ?? '').isNotEmpty) ...[
          const SizedBox(height: 16),
          _buildSectionHeader("Accomplishments"),
          const Text("Academic:", style: TextStyle(fontWeight: FontWeight.bold)),
          Text(data['academicAchievements']),
        ],
        if ((data['sportsAchievements'] ?? '').isNotEmpty) ...[
          const SizedBox(height: 8),
          const Text("Sports:", style: TextStyle(fontWeight: FontWeight.bold)),
          Text(data['sportsAchievements']),
        ],

        const SizedBox(height: 40),
        Center(
          child: Column(
            children: [
              const Text(
                "Note: Contact faculty to update details.",
                style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
              ),
              if (isFaculty)
                Padding(
                  padding: const EdgeInsets.only(top: 16.0),
                  child: ElevatedButton(
                    onPressed: () async {
                      final updated = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => EditStudentDetailsScreen(
                            studentId: targetUid,
                            existingData: _studentData!,
                          ),
                        ),
                      );
                      if (updated == true) {
                        _loadStudentDetails();
                      }
                    },
                    child: const Text("Edit Student Details"),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _buildDetailRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              "$label:",
              style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.black54),
            ),
          ),
          Expanded(
            child: Text(
              value ?? "-",
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkeletonLoader() {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Student Personal Details"),
        backgroundColor: Colors.lightBlueAccent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const Center(child: Skeleton(height: 120, width: 120, borderRadius: 60)),
            const SizedBox(height: 24),
            const Skeleton(height: 56, width: double.infinity),
            const SizedBox(height: 16),
            const Skeleton(height: 56, width: double.infinity),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: const Skeleton(height: 56)),
                const SizedBox(width: 10),
                Expanded(child: const Skeleton(height: 56)),
              ],
            ),
            const SizedBox(height: 16),
            const Skeleton(height: 56, width: double.infinity),
            const SizedBox(height: 16),
            const Skeleton(height: 100, width: double.infinity),
          ],
        ),
      ),
    );
  }
}
