import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import 'dashboard_screen.dart';

class CompleteProfileScreen extends StatefulWidget {
  const CompleteProfileScreen({super.key});

  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  final SupabaseService supabaseService = SupabaseService();

  final nameController = TextEditingController();
  final rollNoController = TextEditingController();
  final degreeController = TextEditingController(text: 'BCA');
  final semesterController = TextEditingController(text: '6');
  final batchController = TextEditingController(text: '2023-26');
  final courseController = TextEditingController(text: 'BCA');
  final facultyCodeController = TextEditingController();

  String selectedRole = 'student';
  bool isLoading = false;

  static const String facultyCode = 'MLSU2026FACULTY';

  @override
  void initState() {
    super.initState();

    final user = FirebaseAuth.instance.currentUser;
    if (user?.displayName != null && user!.displayName!.isNotEmpty) {
      nameController.text = user.displayName!;
    }
  }

  Future<void> completeProfile() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      showMessage('User not logged in');
      return;
    }

    if (nameController.text.trim().isEmpty ||
        degreeController.text.trim().isEmpty ||
        semesterController.text.trim().isEmpty ||
        batchController.text.trim().isEmpty ||
        courseController.text.trim().isEmpty) {
      showMessage('Please fill all required fields');
      return;
    }

    if (selectedRole == 'student' && rollNoController.text.trim().isEmpty) {
      showMessage('Please enter roll number');
      return;
    }

    if (selectedRole == 'teacher' &&
        facultyCodeController.text.trim() != facultyCode) {
      showMessage('Invalid faculty code');
      return;
    }

    setState(() => isLoading = true);

    try {
      await supabaseService.createStudentProfile(
        firebaseUid: user.uid,
        name: nameController.text.trim(),
        email: user.email ?? '',
        role: selectedRole,
        course: courseController.text.trim(),
        semester: semesterController.text.trim(),
        degree: degreeController.text.trim(),
        batch: batchController.text.trim(),
        rollNo: rollNoController.text.trim(),
      );

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const DashboardScreen()),
        (route) => false,
      );
    } catch (e) {
      showMessage(e.toString());
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  Widget roleCard({
    required String role,
    required String title,
    required IconData icon,
  }) {
    final isSelected = selectedRole == role;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => selectedRole = role),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xff1B3C73) : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isSelected
                  ? const Color(0xff1B3C73)
                  : const Color(0xffE4E7F2),
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                color: isSelected ? Colors.white : const Color(0xff1B3C73),
                size: 34,
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xffE4E7F2)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xffE4E7F2)),
        ),
      ),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    rollNoController.dispose();
    degreeController.dispose();
    semesterController.dispose();
    batchController.dispose();
    courseController.dispose();
    facultyCodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email ?? '';

    return Scaffold(
      backgroundColor: const Color(0xffF4F6FB),
      appBar: AppBar(
        backgroundColor: const Color(0xffF4F6FB),
        centerTitle: true,
        title: const Text(
          'Complete Profile',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xff1B3C73),
                    Color(0xff3457D5),
                  ],
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'MLSU University',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Complete your account profile',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    email,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                roleCard(
                  role: 'student',
                  title: 'Student',
                  icon: Icons.school_rounded,
                ),
                const SizedBox(width: 12),
                roleCard(
                  role: 'teacher',
                  title: 'Teacher',
                  icon: Icons.workspace_premium_rounded,
                ),
              ],
            ),
            const SizedBox(height: 20),
            field(
              controller: nameController,
              label: 'Full Name',
              icon: Icons.person_outline,
            ),
            const SizedBox(height: 14),
            if (selectedRole == 'student') ...[
              field(
                controller: rollNoController,
                label: 'Roll Number',
                icon: Icons.confirmation_number_outlined,
              ),
              const SizedBox(height: 14),
            ],
            if (selectedRole == 'teacher') ...[
              field(
                controller: facultyCodeController,
                label: 'Faculty Code',
                icon: Icons.verified_user_outlined,
              ),
              const SizedBox(height: 14),
            ],
            field(
              controller: degreeController,
              label: 'Degree',
              icon: Icons.account_balance_outlined,
            ),
            const SizedBox(height: 14),
            field(
              controller: semesterController,
              label: 'Semester',
              icon: Icons.calendar_month_outlined,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 14),
            field(
              controller: batchController,
              label: 'Batch',
              icon: Icons.groups_outlined,
            ),
            const SizedBox(height: 14),
            field(
              controller: courseController,
              label: 'Course',
              icon: Icons.menu_book_outlined,
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 56,
              child: ElevatedButton(
                onPressed: isLoading ? null : completeProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xff1B3C73),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        'Save & Continue',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
