import 'package:flutter/material.dart';

import '../services/firebase_auth_service.dart';
import '../services/supabase_service.dart';
import 'complete_profile_screen.dart';
import 'login_screen.dart';
import 'teacher_dashboard_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final FirebaseAuthService authService = FirebaseAuthService();
  final SupabaseService supabaseService = SupabaseService();

  bool isLoading = true;
  Map<String, dynamic>? profile;

  @override
  void initState() {
    super.initState();
    checkUserProfile();
  }

  Future<void> checkUserProfile() async {
    final user = authService.currentUser;

    if (user == null) {
      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
      return;
    }

    try {
      final data = await supabaseService.getUserProfile(user.uid);

      if (!mounted) return;

      setState(() {
        profile = data;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        profile = null;
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Profile loading failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xffF4F6FB),
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (profile == null || profile!.isEmpty) {
      return const CompleteProfileScreen();
    }

    return TeacherDashboardScreen(profile: profile!);
  }
}
