import 'package:flutter/material.dart';

import '../services/firebase_auth_service.dart';
import '../services/supabase_service.dart';

class AddSubjectScreen extends StatefulWidget {
  const AddSubjectScreen({super.key});

  @override
  State<AddSubjectScreen> createState() => _AddSubjectScreenState();
}

class _AddSubjectScreenState extends State<AddSubjectScreen> {
  final FirebaseAuthService authService = FirebaseAuthService();
  final SupabaseService supabaseService = SupabaseService();

  final formKey = GlobalKey<FormState>();

  final subjectNameController = TextEditingController();
  final facultyNameController = TextEditingController();

  String selectedDegree = 'BCA';
  String selectedSemester = '6';
  String selectedBatch = '2023-26';

  bool isLoading = false;

  final List<String> degrees = ['BCA', 'BSc', 'BA', 'BCom', 'MCA'];
  final List<String> semesters = ['1', '2', '3', '4', '5', '6'];
  final List<String> batches = ['2023-26', '2024-27', '2025-28'];

  @override
  void dispose() {
    subjectNameController.dispose();
    facultyNameController.dispose();
    super.dispose();
  }

  Future<void> saveSubject() async {
    if (!formKey.currentState!.validate()) return;

    final user = authService.currentUser;

    if (user == null) {
      showMessage('User not logged in');
      return;
    }

    setState(() => isLoading = true);

    try {
      await supabaseService.addSubject(
        firebaseUid: user.uid,
        teacherUid: user.uid,
        subjectName: subjectNameController.text.trim(),
        facultyName: facultyNameController.text.trim(),
        degree: selectedDegree,
        semester: selectedSemester,
        batch: selectedBatch,
      );

      if (!mounted) return;

      showMessage('Subject added successfully');
      Navigator.pop(context, true);
    } catch (e) {
      showMessage('Failed to add subject: $e');
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  String? requiredField(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required';
    }

    return null;
  }

  Widget inputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool required = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        validator: required ? requiredField : null,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget dropdown({
    required String value,
    required List<String> items,
    required String label,
    required Function(String?) onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DropdownButtonFormField<String>(
        value: value,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
        items: items.map((item) {
          return DropdownMenuItem<String>(
            value: item,
            child: Text(item),
          );
        }).toList(),
        onChanged: onChanged,
      ),
    );
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF5F7FB),
      appBar: AppBar(
        title: const Text('Add Subject'),
        backgroundColor: const Color(0xff1E3A8A),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Form(
          key: formKey,
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Subject Details',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Add subject for attendance tracking.',
                      style: TextStyle(
                        color: Color(0xff6B7280),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              inputField(
                controller: subjectNameController,
                label: 'Subject Name',
                icon: Icons.menu_book_outlined,
              ),
              inputField(
                controller: facultyNameController,
                label: 'Faculty Name',
                icon: Icons.person_outline,
                required: false,
              ),
              dropdown(
                value: selectedDegree,
                items: degrees,
                label: 'Degree',
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => selectedDegree = value);
                },
              ),
              dropdown(
                value: selectedSemester,
                items: semesters,
                label: 'Semester',
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => selectedSemester = value);
                },
              ),
              dropdown(
                value: selectedBatch,
                items: batches,
                label: 'Batch',
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => selectedBatch = value);
                },
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: isLoading ? null : saveSubject,
                  icon: isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_rounded),
                  label: Text(isLoading ? 'Saving...' : 'Save Subject'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff1E3A8A),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
