import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/student_model.dart';

class ClassAdvisorScreen extends StatefulWidget {
  final Map<String, dynamic> studentData;
  final String studentId;

  const ClassAdvisorScreen({Key? key, required this.studentData, required this.studentId}) : super(key: key);

  @override
  State<ClassAdvisorScreen> createState() => _ClassAdvisorScreenState();
}

class _ClassAdvisorScreenState extends State<ClassAdvisorScreen> {
  final List<TextEditingController> _controllers = List.generate(8, (index) => TextEditingController());
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    Map<String, String> advisors = Map<String, String>.from(widget.studentData['classAdvisors'] ?? {});
    for (int i = 0; i < 8; i++) {
      _controllers[i].text = advisors[(i + 1).toString()] ?? '';
    }
  }

  Future<void> _saveData() async {
    setState(() => _isLoading = true);
    try {
      Map<String, String> updatedAdvisors = {};
      for (int i = 0; i < 8; i++) {
        if (_controllers[i].text.isNotEmpty) {
          updatedAdvisors[(i + 1).toString()] = _controllers[i].text.trim();
        }
      }

      await FirebaseFirestore.instance.collection('students').doc(widget.studentId).update({
        'classAdvisors': updatedAdvisors,
      });

      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Class Advisor details updated!")));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    for (var controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Class Advisors")),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      children: [
                        Container(
                          decoration: BoxDecoration(border: Border.all(color: Colors.grey)),
                          child: Column(
                            children: [
                              Container(
                                color: Colors.grey[200],
                                padding: const EdgeInsets.all(12.0),
                                child: const Row(
                                  children: [
                                    SizedBox(width: 40, child: Text("Sem", style: TextStyle(fontWeight: FontWeight.bold))),
                                    Expanded(child: Text("Class Advisor Name", style: TextStyle(fontWeight: FontWeight.bold))),
                                  ],
                                ),
                              ),
                              ...List.generate(8, (index) {
                                return Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
                                  child: Row(
                                    children: [
                                      SizedBox(width: 40, child: Text("${index + 1}", style: const TextStyle(fontWeight: FontWeight.bold))),
                                      Expanded(
                                        child: TextFormField(
                                          controller: _controllers[index],
                                          decoration: const InputDecoration(
                                            isDense: true,
                                            border: OutlineInputBorder(),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed: _saveData,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 12),
                    ),
                    child: const Text("Update Advisors"),
                  ),
                ],
              ),
            ),
    );
  }
}
