import 'package:flutter/material.dart';

class AddSubjectScreen extends StatefulWidget {
  const AddSubjectScreen({super.key});

  @override
  State<AddSubjectScreen> createState() => _AddSubjectScreenState();
}

class _AddSubjectScreenState extends State<AddSubjectScreen> {
  final formKey = GlobalKey<FormState>();

  final subjectController = TextEditingController();
  final teacherController = TextEditingController();
  final codeController = TextEditingController();

  @override
  void dispose() {
    subjectController.dispose();
    teacherController.dispose();
    codeController.dispose();
    super.dispose();
  }

  void saveSubject() {
    if (!formKey.currentState!.validate()) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Subject added successfully')),
    );

    Navigator.pop(context, {
      'subject': subjectController.text.trim(),
      'teacher': teacherController.text.trim(),
      'code': codeController.text.trim(),
    });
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
              inputField(
                controller: subjectController,
                label: 'Subject Name',
                icon: Icons.menu_book_outlined,
              ),
              inputField(
                controller: teacherController,
                label: 'Faculty Name',
                icon: Icons.person_outline,
                required: false,
              ),
              inputField(
                controller: codeController,
                label: 'Subject Code',
                icon: Icons.numbers_outlined,
                required: false,
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: saveSubject,
                  icon: const Icon(Icons.save_rounded),
                  label: const Text('Save Subject'),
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
