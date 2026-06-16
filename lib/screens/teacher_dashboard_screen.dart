import 'package:flutter/material.dart';
import '../services/firebase_auth_service.dart';
import '../services/supabase_service.dart';
import 'login_screen.dart';
import 'profile_screen.dart';

class TeacherDashboardScreen extends StatefulWidget {
  final Map<String, dynamic> profile;

  const TeacherDashboardScreen({
    super.key,
    required this.profile,
  });

  @override
  State<TeacherDashboardScreen> createState() => _TeacherDashboardScreenState();
}

class _TeacherDashboardScreenState extends State<TeacherDashboardScreen> {
  final FirebaseAuthService authService = FirebaseAuthService();
  final SupabaseService supabaseService = SupabaseService();

  String selectedDegree = 'BCA';
  String selectedSemester = '1';
  String selectedAcademicYear = '2023-26';
  String selectedSection = 'A';

  final subjectNameController = TextEditingController();
  final facultyNameController = TextEditingController();

  final studentNameController = TextEditingController();
  final studentRollController = TextEditingController();
  final studentEmailController = TextEditingController();

  bool isLoading = false;

  List<Map<String, dynamic>> students = [];
  List<Map<String, dynamic>> subjects = [];
  Map<String, String> todayAttendance = {};

  int? selectedSubjectId;

  final degrees = ['BCA', 'BSc', 'BA', 'BCom', 'MCA'];
  final semesters = ['1', '2', '3', '4', '5', '6'];
  final academicYears = ['2023-26', '2024-27', '2025-28', '2026-29'];
  final sections = ['A', 'B', 'C', 'D', 'E'];

  @override
  void initState() {
    super.initState();

    selectedDegree = getProfileValue('degree', 'BCA');
    selectedSemester = getProfileValue('semester', '1');
    selectedAcademicYear = getProfileValue('academic_year', '2023-26');
    selectedSection = getProfileValue('section', 'A');

    loadData();
  }

  String getProfileValue(String key, String defaultValue) {
    final value = widget.profile[key]?.toString() ?? '';
    return value.isEmpty ? defaultValue : value;
  }

  @override
  void dispose() {
    subjectNameController.dispose();
    facultyNameController.dispose();
    studentNameController.dispose();
    studentRollController.dispose();
    studentEmailController.dispose();
    super.dispose();
  }

  Future<void> loadData() async {
    final user = authService.currentUser;
    if (user == null) return;

    setState(() => isLoading = true);

    try {
      final loadedStudents = await supabaseService.getBatchStudents(
        degree: selectedDegree,
        semester: selectedSemester,
        academicYear: selectedAcademicYear,
        section: selectedSection,
      );

      final loadedSubjects = await supabaseService.getTeacherSubjects(
        teacherUid: user.uid,
        degree: selectedDegree,
        semester: selectedSemester,
        academicYear: selectedAcademicYear,
        section: selectedSection,
      );

      int? subjectId;

      if (loadedSubjects.isNotEmpty) {
        if (selectedSubjectId != null &&
            loadedSubjects.any((s) => s['id'] == selectedSubjectId)) {
          subjectId = selectedSubjectId;
        } else {
          subjectId = loadedSubjects.first['id'] as int;
        }
      }

      List<Map<String, dynamic>> today = [];

      if (subjectId != null) {
        today = await supabaseService.getTodayBatchAttendance(
          teacherUid: user.uid,
          subjectId: subjectId,
        );
      }

      final attendanceMap = <String, String>{};

      for (final item in today) {
        attendanceMap[item['student_uid'].toString()] =
            item['status'].toString();
      }

      if (!mounted) return;

      setState(() {
        students = loadedStudents;
        subjects = loadedSubjects;
        selectedSubjectId = subjectId;
        todayAttendance = attendanceMap;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> loadTodayAttendanceOnly() async {
    final user = authService.currentUser;

    if (user == null || selectedSubjectId == null) return;

    final today = await supabaseService.getTodayBatchAttendance(
      teacherUid: user.uid,
      subjectId: selectedSubjectId!,
    );

    final attendanceMap = <String, String>{};

    for (final item in today) {
      attendanceMap[item['student_uid'].toString()] = item['status'].toString();
    }

    if (!mounted) return;

    setState(() {
      todayAttendance = attendanceMap;
    });
  }

  Future<void> addSubjectDialog() async {
    subjectNameController.clear();
    facultyNameController.text = widget.profile['name']?.toString() ?? '';

    await showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text('Add Subject'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: subjectNameController,
                  decoration: const InputDecoration(
                    labelText: 'Subject Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: facultyNameController,
                  decoration: const InputDecoration(
                    labelText: 'Faculty Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '$selectedDegree • Semester $selectedSemester • $selectedAcademicYear • Batch $selectedSection',
                  style: const TextStyle(color: Colors.black54),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: addSubject,
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  Future<void> addSubject() async {
    final user = authService.currentUser;
    if (user == null) return;

    if (subjectNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Subject name required')),
      );
      return;
    }

    await supabaseService.addSubject(
      firebaseUid: user.uid,
      subjectName: subjectNameController.text.trim(),
      facultyName: facultyNameController.text.trim(),
      degree: selectedDegree,
      semester: selectedSemester,
      academicYear: selectedAcademicYear,
      section: selectedSection,
      teacherUid: user.uid,
    );

    if (!mounted) return;

    Navigator.pop(context);
    await loadData();
  }

  Future<void> addStudentDialog() async {
    studentNameController.clear();
    studentRollController.clear();
    studentEmailController.clear();

    await showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text('Add Student'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: studentNameController,
                  decoration: const InputDecoration(
                    labelText: 'Student Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: studentRollController,
                  decoration: const InputDecoration(
                    labelText: 'Roll Number',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: studentEmailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email Optional',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Class: $selectedDegree • Semester $selectedSemester • $selectedAcademicYear • Batch $selectedSection',
                  style: const TextStyle(color: Colors.black54),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: addStudent,
              child: const Text('Add Student'),
            ),
          ],
        );
      },
    );
  }

  Future<void> addStudent() async {
    if (studentNameController.text.trim().isEmpty ||
        studentRollController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Name and Roll Number required')),
      );
      return;
    }

    await supabaseService.addManualStudent(
      name: studentNameController.text.trim(),
      rollNo: studentRollController.text.trim(),
      email: studentEmailController.text.trim(),
      degree: selectedDegree,
      semester: selectedSemester,
      academicYear: selectedAcademicYear,
      section: selectedSection,
    );

    if (!mounted) return;

    Navigator.pop(context);
    await loadData();
  }

  Future<void> markAttendance({
    required String studentUid,
    required String status,
  }) async {
    final user = authService.currentUser;

    if (user == null || selectedSubjectId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add/select subject first')),
      );
      return;
    }

    setState(() {
      todayAttendance[studentUid] = status;
    });

    await supabaseService.markTeacherAttendance(
      teacherUid: user.uid,
      studentUid: studentUid,
      subjectId: selectedSubjectId!,
      degree: selectedDegree,
      semester: selectedSemester,
      academicYear: selectedAcademicYear,
      section: selectedSection,
      status: status,
    );
  }

  Future<void> markAllPresent() async {
    if (students.isEmpty) return;

    for (final student in students) {
      await markAttendance(
        studentUid: student['firebase_uid'].toString(),
        status: 'Present',
      );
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

  int get presentCount =>
      todayAttendance.values.where((e) => e == 'Present').length;

  int get absentCount =>
      todayAttendance.values.where((e) => e == 'Absent').length;

  int get leaveCount =>
      todayAttendance.values.where((e) => e == 'Leave').length;

  int get notMarkedCount {
    final count = students.length - todayAttendance.length;
    return count < 0 ? 0 : count;
  }

  double get todayPercentage {
    if (students.isEmpty) return 0;
    return (presentCount / students.length) * 100;
  }

  String get selectedSubjectName {
    if (selectedSubjectId == null) return 'No subject selected';

    final match = subjects.where((s) => s['id'] == selectedSubjectId).toList();

    if (match.isEmpty) return 'No subject selected';

    return match.first['subject_name']?.toString() ?? 'Subject';
  }

  Widget dropdown({
    required String value,
    required List<String> items,
    required Function(String?) onChanged,
    required String label,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xffE4E7F2)),
        ),
        child: DropdownButtonFormField<String>(
          value: value,
          decoration: InputDecoration(
            labelText: label,
            border: InputBorder.none,
          ),
          items: items
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final teacherName = widget.profile['name']?.toString() ?? 'Faculty';

    return Scaffold(
      backgroundColor: const Color(0xffF4F6FB),
      appBar: AppBar(
        backgroundColor: const Color(0xffF4F6FB),
        elevation: 0,
        title: const Text(
          'Faculty Attendance Portal',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Profile',
            icon: const Icon(Icons.person),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ProfileScreen(profile: widget.profile),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
            onPressed: logout,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: loadData,
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  facultyHeader(teacherName),
                  const SizedBox(height: 18),
                  filterSection(),
                  const SizedBox(height: 18),
                  actionButtons(),
                  const SizedBox(height: 18),
                  attendanceSummaryCard(),
                  const SizedBox(height: 22),
                  studentSectionHeader(),
                  const SizedBox(height: 10),
                  if (students.isEmpty)
                    emptyStudentsView()
                  else
                    ...students.map((student) {
                      final uid = student['firebase_uid'].toString();
                      final status = todayAttendance[uid] ?? 'Not Marked';
                      return studentAttendanceCard(student, status);
                    }),
                ],
              ),
      ),
    );
  }

  Widget facultyHeader(String teacherName) {
    return Container(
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
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 6),
          Text(
            'Welcome, $teacherName',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: headerStat(
                  title: 'Today Attendance',
                  value: '${todayPercentage.toStringAsFixed(1)}%',
                ),
              ),
              Expanded(
                child: headerStat(
                  title: 'Selected Subject',
                  value: selectedSubjectName,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget headerStat({
    required String title,
    required String value,
  }) {
    return Container(
      margin: const EdgeInsets.only(right: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.14),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget filterSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: formalCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Class Selection',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              dropdown(
                value: selectedDegree,
                items: degrees,
                label: 'Degree',
                onChanged: (v) {
                  setState(() => selectedDegree = v!);
                  loadData();
                },
              ),
              const SizedBox(width: 10),
              dropdown(
                value: selectedSemester,
                items: semesters,
                label: 'Semester',
                onChanged: (v) {
                  setState(() => selectedSemester = v!);
                  loadData();
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              dropdown(
                value: selectedAcademicYear,
                items: academicYears,
                label: 'Academic Year',
                onChanged: (v) {
                  setState(() => selectedAcademicYear = v!);
                  loadData();
                },
              ),
              const SizedBox(width: 10),
              dropdown(
                value: selectedSection,
                items: sections,
                label: 'Batch',
                onChanged: (v) {
                  setState(() => selectedSection = v!);
                  loadData();
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xffE4E7F2)),
            ),
            child: DropdownButtonFormField<int>(
              value: selectedSubjectId,
              decoration: const InputDecoration(
                labelText: 'Subject',
                border: InputBorder.none,
              ),
              items: subjects
                  .map(
                    (s) => DropdownMenuItem<int>(
                      value: s['id'] as int,
                      child: Text(
                        s['subject_name']?.toString() ?? 'Subject',
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) async {
                if (value == null) return;
                setState(() => selectedSubjectId = value);
                await loadTodayAttendanceOnly();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget actionButtons() {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: addStudentDialog,
            icon: const Icon(Icons.person_add_alt_1),
            label: const Text('Add Student'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xff1B3C73),
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: addSubjectDialog,
            icon: const Icon(Icons.menu_book),
            label: const Text('Add Subject'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xff3457D5),
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget attendanceSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: formalCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Today Attendance Summary',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            selectedSubjectId == null
                ? 'Add/select a subject to start marking attendance.'
                : '$selectedDegree • Semester $selectedSemester • $selectedAcademicYear • Batch $selectedSection • $selectedSubjectName',
            style: const TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 18),
          summaryBar('Present', presentCount, students.length, Colors.green),
          summaryBar('Absent', absentCount, students.length, Colors.red),
          summaryBar('Leave', leaveCount, students.length, Colors.orange),
          summaryBar(
            'Not Marked',
            notMarkedCount,
            students.length,
            Colors.blueGrey,
          ),
        ],
      ),
    );
  }

  Widget summaryBar(String label, int value, int total, Color color) {
    final percent = total == 0 ? 0.0 : value / total;

    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              Text('$value / $total'),
            ],
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: percent,
              minHeight: 10,
              backgroundColor: color.withOpacity(0.12),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }

  Widget studentSectionHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Students Attendance',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        TextButton.icon(
          onPressed: students.isEmpty ? null : markAllPresent,
          icon: const Icon(Icons.done_all),
          label: const Text('All Present'),
        ),
      ],
    );
  }

  Widget studentAttendanceCard(Map<String, dynamic> student, String status) {
    final name = student['name']?.toString() ?? 'Student';
    final rollNo = student['roll_no']?.toString() ?? '-';
    final uid = student['firebase_uid'].toString();

    Color statusColor;

    if (status == 'Present') {
      statusColor = Colors.green;
    } else if (status == 'Absent') {
      statusColor = Colors.red;
    } else if (status == 'Leave') {
      statusColor = Colors.orange;
    } else {
      statusColor = Colors.blueGrey;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: formalCardDecoration(),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: const Color(0xff1B3C73).withOpacity(0.08),
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : 'S',
                  style: const TextStyle(
                    color: Color(0xff1B3C73),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Roll No: $rollNo',
                      style: const TextStyle(color: Colors.black54),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              actionButton('Present', Colors.green, () {
                markAttendance(studentUid: uid, status: 'Present');
              }),
              const SizedBox(width: 8),
              actionButton('Absent', Colors.red, () {
                markAttendance(studentUid: uid, status: 'Absent');
              }),
              const SizedBox(width: 8),
              actionButton('Leave', Colors.orange, () {
                markAttendance(studentUid: uid, status: 'Leave');
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget actionButton(String text, Color color, VoidCallback onTap) {
    return Expanded(
      child: SizedBox(
        height: 42,
        child: ElevatedButton(
          onPressed: selectedSubjectId == null ? null : onTap,
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
            ),
          ),
          child: Text(text),
        ),
      ),
    );
  }

  Widget emptyStudentsView() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: formalCardDecoration(),
      child: const Column(
        children: [
          Icon(
            Icons.groups_outlined,
            size: 58,
            color: Color(0xff1B3C73),
          ),
          SizedBox(height: 12),
          Text(
            'No students found',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 6),
          Text(
            'Use Add Student button to add students in the selected class.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54),
          ),
        ],
      ),
    );
  }

  BoxDecoration formalCardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xffE4E7F2)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.035),
          blurRadius: 14,
          offset: const Offset(0, 6),
        ),
      ],
    );
  }
}
