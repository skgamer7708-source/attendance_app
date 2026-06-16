import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/firebase_auth_service.dart';
import '../services/supabase_service.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  final Map<String, dynamic> profile;

  const ProfileScreen({
    super.key,
    required this.profile,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final FirebaseAuthService authService = FirebaseAuthService();
  final SupabaseService supabaseService = SupabaseService();

  bool isUploading = false;
  String profileImageUrl = '';

  @override
  void initState() {
    super.initState();
    profileImageUrl = widget.profile['profile_image']?.toString() ?? '';
  }

  Future<void> pickAndUploadImage() async {
    final user = authService.currentUser;

    if (user == null) {
      showMessage('User not logged in');
      return;
    }

    try {
      final picker = ImagePicker();

      final XFile? pickedImage = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 75,
      );

      if (pickedImage == null) return;

      setState(() => isUploading = true);

      final Uint8List imageBytes = await pickedImage.readAsBytes();

      final String filePath =
          '${user.uid}/${DateTime.now().millisecondsSinceEpoch}.jpg';

      await Supabase.instance.client.storage
          .from('profile_images')
          .uploadBinary(
            filePath,
            imageBytes,
            fileOptions: const FileOptions(
              upsert: true,
              contentType: 'image/jpeg',
            ),
          );

      final String publicUrl = Supabase.instance.client.storage
          .from('profile_images')
          .getPublicUrl(filePath);

      await supabaseService.updateProfileImage(
        firebaseUid: user.uid,
        imageUrl: publicUrl,
      );

      if (!mounted) return;

      setState(() {
        profileImageUrl = publicUrl;
        isUploading = false;
      });

      showMessage('Profile picture updated successfully');
    } catch (e) {
      if (!mounted) return;

      setState(() => isUploading = false);
      showMessage(e.toString());
    }
  }

  Future<void> logout() async {
    await authService.logout();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String firstLetter(String value) {
    if (value.trim().isEmpty) return 'U';
    return value.trim()[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.profile['name']?.toString() ?? 'User';
    final email = widget.profile['email']?.toString() ?? '';
    final role = widget.profile['role']?.toString() ?? '';
    final college =
        widget.profile['college_name']?.toString() ?? 'MLSU University';
    final degree = widget.profile['degree']?.toString() ?? '';
    final semester = widget.profile['semester']?.toString() ?? '';
    final batch = widget.profile['batch']?.toString() ?? '';
    final course = widget.profile['course']?.toString() ?? '';
    final rollNo = widget.profile['roll_no']?.toString() ?? '';

    final bool isTeacher = role == 'teacher';

    return Scaffold(
      backgroundColor: const Color(0xffF4F6FB),
      appBar: AppBar(
        backgroundColor: const Color(0xffF4F6FB),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Profile',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xff1B2430),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xff1B3C73),
                  Color(0xff3457D5),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xff1B3C73).withOpacity(0.25),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 55,
                      backgroundColor: Colors.white,
                      backgroundImage: profileImageUrl.isNotEmpty
                          ? NetworkImage(profileImageUrl)
                          : null,
                      child: profileImageUrl.isEmpty
                          ? Text(
                              firstLetter(name),
                              style: const TextStyle(
                                color: Color(0xff1B3C73),
                                fontSize: 42,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : null,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: InkWell(
                        onTap: isUploading ? null : pickAndUploadImage,
                        borderRadius: BorderRadius.circular(50),
                        child: CircleAvatar(
                          radius: 20,
                          backgroundColor: Colors.white,
                          child: isUploading
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Icons.camera_alt_rounded,
                                  color: Color(0xff1B3C73),
                                  size: 20,
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isTeacher ? 'FACULTY / TEACHER' : 'STUDENT',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          sectionTitle('Account Information'),
          infoTile(
            icon: Icons.email_outlined,
            title: 'Email',
            value: email,
          ),
          infoTile(
            icon: Icons.account_balance_outlined,
            title: 'College',
            value: college,
          ),
          infoTile(
            icon: Icons.verified_user_outlined,
            title: 'Role',
            value: isTeacher ? 'Teacher' : 'Student',
          ),
          const SizedBox(height: 10),
          sectionTitle('Academic Details'),
          infoTile(
            icon: Icons.school_outlined,
            title: 'Degree',
            value: degree,
          ),
          infoTile(
            icon: Icons.menu_book_outlined,
            title: 'Course',
            value: course,
          ),
          infoTile(
            icon: Icons.calendar_month_outlined,
            title: 'Semester',
            value: semester,
          ),
          infoTile(
            icon: Icons.groups_outlined,
            title: 'Batch',
            value: batch,
          ),
          if (!isTeacher && rollNo.isNotEmpty)
            infoTile(
              icon: Icons.confirmation_number_outlined,
              title: 'Roll Number',
              value: rollNo,
            ),
          const SizedBox(height: 24),
          SizedBox(
            height: 54,
            child: ElevatedButton.icon(
              onPressed: logout,
              icon: const Icon(Icons.logout_rounded),
              label: const Text(
                'Logout',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xffD93025),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, left: 2),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Color(0xff1B2430),
        ),
      ),
    );
  }

  Widget infoTile({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xffE4E7F2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 44,
            width: 44,
            decoration: BoxDecoration(
              color: const Color(0xff1B3C73).withOpacity(0.08),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              color: const Color(0xff1B3C73),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value.trim().isEmpty ? '-' : value,
                  style: const TextStyle(
                    color: Color(0xff1B2430),
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
