class Student {
  final String uid;
  final String name;
  final String registerNo;
  final String programme;
  final String dob;
  final String bloodGroup;
  final String fatherName;
  final String motherName;
  final int annualIncomeFather;
  final int annualIncomeMother;
  final String address;
  final String email;
  final String phone;
  final String? photo; // ✅ Nullable for optional profile photo
  final String department;
  final int admissionYear;
  final String batch; // e.g. "2022-2026"
  // New Fields
  final String sex;
  final String community; // OC/BCM/BC/MBC/SC/ST/SCA
  final String aadharNumber;
  final bool isProfileComplete; // ✅ New field for dashboard alerts
  
  // Parent/Guardian Details
  final String fatherPhone;
  final String fatherEducation;
  final String fatherOccupation;
  final String motherPhone;
  final String motherEducation;
  final String motherOccupation;
  final String guardianName;
  final String guardianPhone;
  final String guardianEducation;
  final String guardianOccupation;
  final int guardianIncome;

  // Education - 10th
  final String std10School;
  final String std10Board; // State/Matric/CBSE
  final int std10Year;
  final double std10Marks; // Percentage or Grade
  final String std10Place; // New
  final String std10Division; // New

  // Education - 12th / Diploma
  final String educationStream; // "HSC" or "Diploma"
  final String std12School;
  final String std12Board;
  final int std12Year;
  final double std12Physics;
  final double std12Chemistry;
  final double std12Maths;
  final double std12Total;
  final double std12Cutoff;
  final String std12Place; // New
  final String std12Division; // New

  // Admission & Transport
  final String admissionType; // DOTE / Management
  final String admissionCategory; // Regular / Lateral Entry
  final String tneaRank;
  final String communityRank;
  final String scholarship;
  final String accommodation; // Day Scholar / Hostel
  final String transportMode; // College Bus / Train / Bus / Own
  final String vehicleName;
  final String vehicleNo;

  // Accomplishments
  final String academicAchievements;
  final String sportsAchievements;

  // Class Advisor
  final Map<String, String> classAdvisors; // {'1': 'Name', '2': 'Name', ...}

  Student({
    required this.uid,
    required this.name,
    required this.registerNo,
    required this.programme,
    required this.dob,
    required this.bloodGroup,
    required this.fatherName,
    required this.motherName,
    required this.annualIncomeFather,
    required this.annualIncomeMother,
    required this.address,
    required this.email,
    required this.phone,
    this.photo,
    required this.department,
    required this.admissionYear,
    this.batch = '',
    
    // Defaults for new fields to ensure backward compatibility
    this.sex = '',
    this.community = '',
    this.aadharNumber = '',
    this.fatherPhone = '',
    this.fatherEducation = '',
    this.fatherOccupation = '',
    this.motherPhone = '',
    this.motherEducation = '',
    this.motherOccupation = '',
    this.guardianName = '',
    this.guardianPhone = '',
    this.guardianEducation = '',
    this.guardianOccupation = '',
    this.guardianIncome = 0,
    this.std10School = '',
    this.std10Board = '',
    this.std10Year = 0,
    this.std10Marks = 0.0,
    this.std10Place = '',
    this.std10Division = '',
    this.educationStream = 'HSC', // Default to HSC
    this.std12School = '',
    this.std12Board = '',
    this.std12Year = 0,
    this.std12Physics = 0.0,
    this.std12Chemistry = 0.0,
    this.std12Maths = 0.0,
    this.std12Total = 0.0,
    this.std12Cutoff = 0.0,
    this.std12Place = '',
    this.std12Division = '',
    this.admissionType = '',
    this.admissionCategory = '',
    this.tneaRank = '',
    this.communityRank = '',
    this.scholarship = '',
    this.accommodation = '',
    this.transportMode = '',
    this.vehicleName = '',
    this.vehicleNo = '',
    this.academicAchievements = '',
    this.sportsAchievements = '',
    this.classAdvisors = const {},
    this.isProfileComplete = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'registerNo': registerNo,
      'programme': programme,
      'dob': dob,
      'bloodGroup': bloodGroup,
      'fatherName': fatherName,
      'motherName': motherName,
      'annualIncomeFather': annualIncomeFather,
      'annualIncomeMother': annualIncomeMother,
      'address': address,
      'email': email,
      'phone': phone,
      'photo': photo,
      'department': department,
      'admissionYear': admissionYear,
      'batch': batch,
      // New Fields
      'sex': sex,
      'community': community,
      'aadharNumber': aadharNumber,
      'fatherPhone': fatherPhone,
      'fatherEducation': fatherEducation,
      'fatherOccupation': fatherOccupation,
      'motherPhone': motherPhone,
      'motherEducation': motherEducation,
      'motherOccupation': motherOccupation,
      'guardianName': guardianName,
      'guardianPhone': guardianPhone,
      'guardianEducation': guardianEducation,
      'guardianOccupation': guardianOccupation,
      'guardianIncome': guardianIncome,
      'std10School': std10School,
      'std10Board': std10Board,
      'std10Year': std10Year,
      'std10Marks': std10Marks,
      'std10Place': std10Place,
      'std10Division': std10Division,
      'educationStream': educationStream,
      'std12School': std12School,
      'std12Board': std12Board,
      'std12Year': std12Year,
      'std12Physics': std12Physics,
      'std12Chemistry': std12Chemistry,
      'std12Maths': std12Maths,
      'std12Total': std12Total,
      'std12Cutoff': std12Cutoff,
      'std12Place': std12Place,
      'std12Division': std12Division,
      'admissionType': admissionType,
      'admissionCategory': admissionCategory,
      'tneaRank': tneaRank,
      'communityRank': communityRank,
      'scholarship': scholarship,
      'accommodation': accommodation,
      'transportMode': transportMode,
      'vehicleName': vehicleName,
      'vehicleNo': vehicleNo,
      'academicAchievements': academicAchievements,
      'sportsAchievements': sportsAchievements,
      'classAdvisors': classAdvisors,
      'isProfileComplete': isProfileComplete,
    };
  }

  factory Student.fromMap(Map<String, dynamic> map) {
    return Student(
      uid: map['uid'] ?? '',
      name: map['name'] ?? '',
      registerNo: map['registerNo'] ?? '',
      programme: map['programme'] ?? '',
      dob: map['dob'] ?? '',
      bloodGroup: map['bloodGroup'] ?? '',
      fatherName: map['fatherName'] ?? '',
      motherName: map['motherName'] ?? '',
      annualIncomeFather: (map['annualIncomeFather'] ?? 0) is int
          ? (map['annualIncomeFather'] ?? 0)
          : int.tryParse(map['annualIncomeFather'].toString()) ?? 0,
      annualIncomeMother: (map['annualIncomeMother'] ?? 0) is int
          ? (map['annualIncomeMother'] ?? 0)
          : int.tryParse(map['annualIncomeMother'].toString()) ?? 0,
      address: map['address'] ?? '',
      email: map['email'] ?? '',
      phone: map['phone'] ?? '',
      photo: map['photo'],
      department: map['department'] ?? '',
      admissionYear: (map['admissionYear'] ?? 0) is int
          ? (map['admissionYear'] ?? 0)
          : int.tryParse(map['admissionYear'].toString()) ?? DateTime.now().year,
      batch: map['batch'] ?? '',
      // Defaulting new fields safely
      sex: map['sex'] ?? '',
      community: map['community'] ?? '',
      aadharNumber: map['aadharNumber'] ?? '',
      fatherPhone: map['fatherPhone'] ?? '',
      fatherEducation: map['fatherEducation'] ?? '',
      fatherOccupation: map['fatherOccupation'] ?? '',
      motherPhone: map['motherPhone'] ?? '',
      motherEducation: map['motherEducation'] ?? '',
      motherOccupation: map['motherOccupation'] ?? '',
      guardianName: map['guardianName'] ?? '',
      guardianPhone: map['guardianPhone'] ?? '',
      guardianEducation: map['guardianEducation'] ?? '',
      guardianOccupation: map['guardianOccupation'] ?? '',
      guardianIncome: (map['guardianIncome'] ?? 0) is int ? (map['guardianIncome'] ?? 0) : int.tryParse(map['guardianIncome'].toString()) ?? 0,
      std10School: map['std10School'] ?? '',
      std10Board: map['std10Board'] ?? '',
      std10Year: (map['std10Year'] ?? 0) is int ? (map['std10Year'] ?? 0) : int.tryParse(map['std10Year'].toString()) ?? 0,
      std10Marks: (map['std10Marks'] ?? 0).toDouble(),
      std10Place: map['std10Place'] ?? '',
      std10Division: map['std10Division'] ?? '',
      educationStream: map['educationStream'] ?? 'HSC',
      std12School: map['std12School'] ?? '',
      std12Board: map['std12Board'] ?? '',
      std12Year: (map['std12Year'] ?? 0) is int ? (map['std12Year'] ?? 0) : int.tryParse(map['std12Year'].toString()) ?? 0,
      std12Physics: (map['std12Physics'] ?? 0).toDouble(),
      std12Chemistry: (map['std12Chemistry'] ?? 0).toDouble(),
      std12Maths: (map['std12Maths'] ?? 0).toDouble(),
      std12Total: (map['std12Total'] ?? 0).toDouble(),
      std12Cutoff: (map['std12Cutoff'] ?? 0).toDouble(),
      std12Place: map['std12Place'] ?? '',
      std12Division: map['std12Division'] ?? '',
      admissionType: map['admissionType'] ?? '',
      admissionCategory: map['admissionCategory'] ?? '',
      tneaRank: map['tneaRank'] ?? '',
      communityRank: map['communityRank'] ?? '',
      scholarship: map['scholarship'] ?? '',
      accommodation: map['accommodation'] ?? '',
      transportMode: map['transportMode'] ?? '',
      vehicleName: map['vehicleName'] ?? '',
      vehicleNo: map['vehicleNo'] ?? '',
      academicAchievements: map['academicAchievements'] ?? '',
      sportsAchievements: map['sportsAchievements'] ?? '',
      classAdvisors: Map<String, String>.from(map['classAdvisors'] ?? {}),
      isProfileComplete: map['isProfileComplete'] ?? false,
    );
  }

  // Helper to calculate current year or "Passed Out"
  String get currentYearString {
    if (admissionYear == 0) return 'N/A';
    
    final now = DateTime.now();
    // Academic year starts around June. 
    // If we are in or after June, we consider the current year as a new academic start.
    int yearDiff = now.year - admissionYear;
    if (now.month < 6) {
      yearDiff -= 1;
    }
    
    int currentYear = yearDiff + 1;
    
    if (currentYear <= 0) return 'Not Started';
    if (currentYear > 4) return 'Passed Out';
    return '$currentYear';
  }
}
