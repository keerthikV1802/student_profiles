import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'skeleton_loader.dart';

class PerformanceStatistics extends StatefulWidget {
  const PerformanceStatistics({super.key});

  @override
  State<PerformanceStatistics> createState() => _PerformanceStatisticsState();
}

class SemesterData {
  final int semester;
  final double attendance;
  final double gpa;
  final double internal;

  SemesterData(this.semester, this.attendance, this.gpa, this.internal);
}

class _PerformanceStatisticsState extends State<PerformanceStatistics> {
  List<SemesterData> _semesterStats = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchStats();
  }

  Future<void> _fetchStats() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    try {
      List<SemesterData> stats = [];
      final List<String> semesters = [
        'Semester 1', 'Semester 2', 'Semester 3', 'Semester 4',
        'Semester 5', 'Semester 6', 'Semester 7', 'Semester 8'
      ];

      for (var semName in semesters) {
        final semNum = int.tryParse(semName.replaceAll(RegExp(r'[^0-9]'), ''));
        if (semNum == null) continue;

        final semRef = FirebaseFirestore.instance
            .collection('students')
            .doc(uid)
            .collection('semesters')
            .doc(semName);

        // Fetch Academic Performance for Attendance & Internals
        final perfSnap = await semRef.collection('academicPerformance').get();
        double totalAttd = 0;
        double totalInternalSum = 0;
        int subjectCount = 0;

        for (var doc in perfSnap.docs) {
          final data = doc.data();
          final attd = (data['attendancePercentage'] ?? 0.0).toDouble();
          
          // Calculate internal mark for this subject: avg of UT1-UT5
          double utAvg = (
            (data['ut1'] ?? 0) + 
            (data['ut2'] ?? 0) + 
            (data['ut3'] ?? 0) + 
            (data['ut4'] ?? 0) + 
            (data['ut5'] ?? 0)
          ) / 5.0;

          totalAttd += attd;
          totalInternalSum += utAvg;
          subjectCount++;
        }

        final avgAttd = subjectCount > 0 ? (totalAttd / subjectCount).clamp(0.0, 100.0) : 0.0;
        final avgInternal = subjectCount > 0 ? (totalInternalSum / subjectCount) : 0.0;
        
        // Auto-detect scale: standard is 25, but if any mark > 25, assume 100
        double maxInternal = 25.0;
        for (var doc in perfSnap.docs) {
          final d = doc.data();
          if ((d['ut1'] ?? 0) > 25 || (d['ut2'] ?? 0) > 25 || (d['ut3'] ?? 0) > 25 || (d['ut4'] ?? 0) > 25 || (d['ut5'] ?? 0) > 25) {
            maxInternal = 100.0;
            break;
          }
        }
        
        final scaledInternal = ((avgInternal / maxInternal) * 100.0).clamp(0.0, 100.0);

        // Fetch GPA - Calculate from individual course marks
        final marksSnap = await semRef.collection('semesterMarks').get();
        double gpa = 0.0;
        if (marksSnap.docs.isNotEmpty) {
          double totalPoints = 0;
          int totalCredits = 0;
          for (var doc in marksSnap.docs) {
            final data = doc.data();
            final grade = (data['grade'] ?? '').toString().toUpperCase();
            final credits = int.tryParse(data['credits'].toString()) ?? 0;
            
            double gp = 0.0;
            switch (grade) {
              case "O": gp = 10.0; break;
              case "A+": gp = 9.0; break;
              case "A": gp = 8.0; break;
              case "B+": gp = 7.0; break;
              case "B": gp = 6.0; break;
              case "C": gp = 5.0; break;
              default: gp = 0.0;
            }
            totalPoints += gp * credits;
            totalCredits += credits;
          }
          gpa = totalCredits > 0 ? (totalPoints / totalCredits).clamp(0.0, 10.0) : 0.0;
        }

        if (avgAttd > 0 || gpa > 0 || scaledInternal > 0) {
          stats.add(SemesterData(semNum, avgAttd, gpa, scaledInternal));
        }
      }

      stats.sort((a, b) => a.semester.compareTo(b.semester));

      if (mounted) {
        setState(() {
          _semesterStats = stats;
          _isLoading = false;
        });
      }
    } catch (e) {
      print("Error fetching stats: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.all(20.0),
        child: Skeleton(height: 240, width: double.infinity, borderRadius: 24),
      );
    }
    if (_semesterStats.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Performance Trends",
                style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF1A1C1E)),
              ),
              const SizedBox(width: 8),
              _buildLegend(),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            height: 240,
            padding: const EdgeInsets.only(top: 16, right: 24, bottom: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: LineChart(
              LineChartData(
                minX: 0.5,
                maxX: 8.5,
                minY: 0,
                maxY: 110,
                clipData: const FlClipData.all(),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => Colors.blueGrey.withOpacity(0.9),
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((spot) {
                        String label = "";
                        String val = "";
                        if (spot.barIndex == 0) {
                          label = "Attd";
                          val = "${spot.y.toStringAsFixed(1)}%";
                        } else if (spot.barIndex == 1) {
                          label = "GPA";
                          val = (spot.y / 10).toStringAsFixed(2);
                        } else {
                          label = "Internal";
                          val = "${spot.y.toStringAsFixed(1)}%";
                        }
                        return LineTooltipItem(
                          "$label: $val",
                          GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                        );
                      }).toList();
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        if (value % 1 != 0) return const SizedBox();
                        final sem = value.toInt();
                        if (sem < 1 || sem > 8) return const SizedBox();
                        return Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(
                            "S$sem",
                            style: TextStyle(color: Colors.grey[600], fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      getTitlesWidget: (value, meta) {
                        if (value % 25 != 0) return const SizedBox();
                        return Text(
                          value.toInt().toString(),
                          style: TextStyle(color: Colors.grey[400], fontSize: 10),
                        );
                      },
                    ),
                  ),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: true,
                  getDrawingHorizontalLine: (val) => FlLine(color: Colors.grey[100]!, strokeWidth: 1),
                  getDrawingVerticalLine: (val) => FlLine(color: Colors.grey[100]!, strokeWidth: 1),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  // Attendance Line
                  LineChartBarData(
                    spots: _semesterStats.map((d) => FlSpot(d.semester.toDouble(), d.attendance)).toList(),
                    isCurved: false,
                    color: Colors.tealAccent[700],
                    barWidth: 3,
                    dotData: const FlDotData(show: true),
                    belowBarData: BarAreaData(show: true, color: Colors.tealAccent[700]!.withOpacity(0.05)),
                  ),
                  // GPA Line
                  LineChartBarData(
                    spots: _semesterStats.map((d) => FlSpot(d.semester.toDouble(), d.gpa * 10)).toList(),
                    isCurved: false,
                    color: Colors.orangeAccent,
                    barWidth: 3,
                    dotData: const FlDotData(show: true),
                    belowBarData: BarAreaData(show: false),
                  ),
                  // Internal Marks Line
                  LineChartBarData(
                    spots: _semesterStats.map((d) => FlSpot(d.semester.toDouble(), d.internal)).toList(),
                    isCurved: false,
                    color: Colors.purpleAccent,
                    barWidth: 3,
                    dashArray: [6, 4],
                    dotData: const FlDotData(show: true),
                    belowBarData: BarAreaData(show: false),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegend() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _legendItem("Attendance", Colors.tealAccent[700]!),
        const SizedBox(height: 4),
        _legendItem("GPA", Colors.orangeAccent),
        const SizedBox(height: 4),
        _legendItem("Internal Marks", Colors.purpleAccent, isDashed: true),
      ],
    );
  }

  Widget _legendItem(String label, Color color, {bool isDashed = false}) {
    return Row(
      children: [
        if (isDashed)
          Row(
            children: List.generate(3, (index) => Container(
              width: 4, height: 2, 
              margin: const EdgeInsets.symmetric(horizontal: 1),
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(1)),
            )),
          )
        else
          Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: GoogleFonts.outfit(fontSize: 11, color: Colors.grey[700], fontWeight: FontWeight.w500)),
      ],
    );
  }
}
