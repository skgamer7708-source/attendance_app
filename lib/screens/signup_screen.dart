import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/firebase_auth_service.dart';
import '../services/supabase_service.dart';
import 'dashboard_screen.dart';
import 'login_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final rollNoController = TextEditingController();

  final courseController = TextEditingController(text: 'BCA');
  final degreeController = TextEditingController(text: 'BCA');
  final semesterController = TextEditingController(text: '6');
  final academicYearController = TextEditingController(text: '2023-26');
  final sectionController = TextEditingController(text: 'A');

  final FirebaseAuthService authService = FirebaseAuthService();
  final SupabaseService supabaseService = SupabaseService();

  String selectedRole = 'student';
  bool isLoading = false;
  bool hidePassword = true;

  Future<void> signupUser() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text.trim();
    final rollNo = rollNoController.text.trim();

    final course = courseController.text.trim();
    final degree = degreeController.text.trim();
    final semester = semesterController.text.trim();
    final academicYear = academicYearController.text.trim();
    final section = sectionController.text.trim().toUpperCase();

    if (name.isEmpty ||
        email.isEmpty ||
        password.isEmpty ||
        course.isEmpty ||
        degree.isEmpty ||
        semester.isEmpty ||
        academicYear.isEmpty ||
        section.isEmpty) {
      showMessage('Please fill all required fields');
      return;
    }

    if (password.length < 6) {
      showMessage('Password minimum 6 characters ka hona chahiye');
      return;
    }

    if (selectedRole == 'student' && rollNo.isEmpty) {
      showMessage('Please enter roll number');
      return;
    }

    setState(() => isLoading = true);

    try {
      User? user;

      try {
        final userCredential = await authService.signUp(
          email: email,
          password: password,
        );

        user = userCredential.user;
      } on FirebaseAuthException catch (e) {
        if (e.code == 'email-already-in-use') {
          final loginCredential = await authService.login(
            email: email,
            password: password,
          );

          user = loginCredential.user;
        } else {
          rethrow;
        }
      }

      if (user == null) {
        throw Exception('User not created');
      }

      final existingProfile = await supabaseService.getUserProfile(user.uid);

      if (existingProfile != null) {
        final existingRole =
            existingProfile['role']?.toString().toLowerCase() ?? 'student';

        if (existingRole != selectedRole) {
          await authService.logout();

          if (!mounted) return;

          showMessage(
            existingRole == 'teacher'
                ? 'Ye email already Teacher account ke liye registered hai. Isse Student account nahi ban sakta.'
                : 'Ye email already Student account ke liye registered hai. Isse Teacher account nahi ban sakta.',
          );

          return;
        }

        if (!mounted) return;

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const DashboardScreen()),
          (route) => false,
        );

        return;
      }

      await supabaseService.createStudentProfile(
        firebaseUid: user.uid,
        name: name,
        email: email,
        role: selectedRole,
        course: course,
        semester: semester,
        degree: degree,

        // old compatibility
        batch: section,

        // new proper system
        academicYear: academicYear,
        section: section,

        rollNo: selectedRole == 'student' ? rollNo : '',
      );

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const DashboardScreen()),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      String message = 'Signup failed';

      if (e.code == 'email-already-in-use') {
        message = 'Is email se account already hai. Login karo.';
      } else if (e.code == 'invalid-credential' || e.code == 'wrong-password') {
        message =
            'Email already hai but password galat hai. Login screen me Forgot Password use karo.';
      } else if (e.code == 'weak-password') {
        message = 'Password minimum 6 characters ka rakho.';
      } else if (e.code == 'invalid-email') {
        message = 'Invalid email address.';
      } else {
        message = e.message ?? e.code;
      }

      showMessage(message);
    } catch (e) {
      showMessage(e.toString());
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Widget customField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isPassword = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      obscureText: isPassword ? hidePassword : false,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        suffixIcon: isPassword
            ? IconButton(
                icon: Icon(
                  hidePassword ? Icons.visibility_off : Icons.visibility,
                ),
                onPressed: () {
                  setState(() {
                    hidePassword = !hidePassword;
                  });
                },
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xffE4E7F2)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xffE4E7F2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: Color(0xff1B3C73),
            width: 1.4,
          ),
        ),
      ),
    );
  }

  Widget roleCard({
    required String role,
    required String title,
    required IconData icon,
  }) {
    final bool isSelected = selectedRole == role;

    return Expanded(
      child: GestureDetector(
        onTap: isLoading
            ? null
            : () {
                setState(() {
                  selectedRole = role;
                });
              },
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
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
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

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    rollNoController.dispose();
    courseController.dispose();
    degreeController.dispose();
    semesterController.dispose();
    academicYearController.dispose();
    sectionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isStudent = selectedRole == 'student';

    return Scaffold(
      backgroundColor: const Color(0xffF4F6FB),
      appBar: AppBar(
        backgroundColor: const Color(0xffF4F6FB),
        centerTitle: true,
        title: const Text(
          'Create Account',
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
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'MLSU University',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Attendance Management System',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Create or continue your account',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Select Account Type',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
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
            const SizedBox(height: 22),
            customField(
              controller: nameController,
              label: 'Full Name',
              icon: Icons.person_outline,
            ),
            const SizedBox(height: 14),
            customField(
              controller: emailController,
              label: 'Email',
              icon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 14),
            customField(
              controller: passwordController,
              label: 'Password',
              icon: Icons.lock_outline,
              isPassword: true,
            ),
            const SizedBox(height: 14),
            if (isStudent) ...[
              customField(
                controller: rollNoController,
                label: 'Roll Number',
                icon: Icons.confirmation_number_outlined,
              ),
              const SizedBox(height: 14),
            ],
            customField(
              controller: degreeController,
              label: 'Degree',
              icon: Icons.account_balance_outlined,
            ),
            const SizedBox(height: 14),
            customField(
              controller: semesterController,
              label: 'Semester',
              icon: Icons.calendar_month_outlined,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 14),
            customField(
              controller: academicYearController,
              label: 'Academic Year',
              icon: Icons.date_range_outlined,
            ),
            const SizedBox(height: 14),
            customField(
              controller: sectionController,
              label: 'Batch / Section',
              icon: Icons.groups_outlined,
            ),
            const SizedBox(height: 14),
            customField(
              controller: courseController,
              label: 'Course',
              icon: Icons.menu_book_outlined,
            ),
            const SizedBox(height: 26),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: isLoading ? null : signupUser,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xff1B3C73),
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey.shade300,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        'Create / Continue',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Already have an account? '),
                GestureDetector(
                  onTap: isLoading
                      ? null
                      : () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const LoginScreen(),
                            ),
                          );
                        },
                  child: const Text(
                    'Login',
                    style: TextStyle(
                      color: Color(0xff1B3C73),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xffEAF1FF),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xffB9CCFF)),
              ),
              child: const Text(
                'Note: One email can be used for only one role. A Student email cannot be used to create a Teacher account, and a Teacher email cannot be used to create a Student account.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xff1B3C73),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
