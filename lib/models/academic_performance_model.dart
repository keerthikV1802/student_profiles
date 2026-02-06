class AcademicPerformance {
  final String? id;
  final String subjectName;
  final String facultyName;
  final int ut1;
  final int ut2;
  final int ut3;
  final int ut4;
  final int ut5;
  final int seminar;
  final int caseStudy;
  final int miniProject;
  final double attendancePercentage;

  AcademicPerformance({
    this.id,
    required this.subjectName,
    required this.facultyName,
    this.ut1 = 0,
    this.ut2 = 0,
    this.ut3 = 0,
    this.ut4 = 0,
    this.ut5 = 0,
    this.seminar = 0,
    this.caseStudy = 0,
    this.miniProject = 0,
    this.attendancePercentage = 0.0,
  });

  Map<String, dynamic> toMap() {
    return {
      "subjectName": subjectName,
      "facultyName": facultyName,
      "ut1": ut1,
      "ut2": ut2,
      "ut3": ut3,
      "ut4": ut4,
      "ut5": ut5,
      "seminar": seminar,
      "caseStudy": caseStudy,
      "miniProject": miniProject,
      "attendancePercentage": attendancePercentage,
    };
  }

  factory AcademicPerformance.fromMap(Map<String, dynamic> map, String id) {
    return AcademicPerformance(
      id: id,
      subjectName: map["subjectName"] ?? '',
      facultyName: map["facultyName"] ?? '',
      ut1: map["ut1"] ?? 0,
      ut2: map["ut2"] ?? 0,
      ut3: map["ut3"] ?? 0,
      ut4: map["ut4"] ?? 0,
      ut5: map["ut5"] ?? 0,
      seminar: map["seminar"] ?? 0,
      caseStudy: map["caseStudy"] ?? 0,
      miniProject: map["miniProject"] ?? 0,
      attendancePercentage: (map["attendancePercentage"] ?? 0.0).toDouble(),
    );
  }
}
