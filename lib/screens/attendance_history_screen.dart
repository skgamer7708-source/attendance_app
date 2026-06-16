import 'package:flutter/material.dart';

import '../services/firebase_auth_service.dart';
import '../services/supabase_service.dart';

class AttendanceHistoryScreen extends StatefulWidget {
  final Map<String, dynamic> profile;

  const AttendanceHistoryScreen({
    super.key,
    this.profile = const {},
  });

  @override
  State<AttendanceHistoryScreen> createState() =>
      _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  final FirebaseAuthService authService = FirebaseAuthService();
  final SupabaseService supabaseService = SupabaseService();

  bool loading = true;

  String selectedDegree = 'BCA';
  String selectedSemester = '1';
  String selectedAcademicYear = '2023-26';
  String selectedSection = 'A';

  DateTime selectedDate = DateTime.now();

  final List<String> degrees = ['BCA', 'BSc', 'BA', 'BCom', 'MCA'];
  final List<String> semesters = ['1', '2', '3', '4', '5', '6'];
  final List<String> academicYears = [
    '2023-26',
    '2024-27',
    '2025-28',
    '2026-29',
  ];
  final List<String> sections = ['A', 'B', 'C', 'D', 'E'];

  List<Map<String, dynamic>> students = [];
  List<Map<String, dynamic>> subjects = [];
  Map<String, String> attendanceMap = {};

  int? selectedSubjectId;

  @override
  void initState() {
    super.initState();

    selectedDegree = getProfileValue('degree', 'BCA');
    selectedSemester = getProfileValue('semester', '1');
    selectedAcademicYear = getProfileValue('academic_year', '2023-26');
    selectedSection = getProfileValue('section', 'A');

    loadHistory();
  }

  String getProfileValue(String key, String defaultValue) {
    final value = widget.profile[key]?.toString() ?? '';
    return value.trim().isEmpty ? defaultValue : value;
  }

  String get selectedDateDbText {
    final y = selectedDate.year.toString();
    final m = selectedDate.month.toString().padLeft(2, '0');
    final d = selectedDate.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String get selectedDateDisplayText {
    final d = selectedDate.day.toString().padLeft(2, '0');
    final m = selectedDate.month.toString().padLeft(2, '0');
    final y = selectedDate.year.toString();
    return '$d-$m-$y';
  }

  Future<void> pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked == null) return;

    setState(() {
      selectedDate = picked;
    });

    await loadSubjectAttendanceOnly();
  }

  Future<void> loadHistory() async {
    final user = authService.currentUser;

    if (user == null) {
      if (mounted) setState(() => loading = false);
      return;
    }

    if (mounted) setState(() => loading = true);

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
            loadedSubjects
                .any((subject) => subject['id'] == selectedSubjectId)) {
          subjectId = selectedSubjectId;
        } else {
          subjectId = loadedSubjects.first['id'] as int;
        }
      }

      final Map<String, String> map = {};

      for (final student in loadedStudents) {
        map[student['firebase_uid'].toString()] = 'Not Marked';
      }

      if (subjectId != null) {
        final attendance = await supabaseService.getBatchAttendanceByDate(
          teacherUid: user.uid,
          subjectId: subjectId,
          date: selectedDateDbText,
        );

        for (final item in attendance) {
          map[item['student_uid'].toString()] = item['status'].toString();
        }
      }

      if (!mounted) return;

      setState(() {
        students = loadedStudents;
        subjects = loadedSubjects;
        selectedSubjectId = subjectId;
        attendanceMap = map;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => loading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load history: $e')),
      );
    }
  }

  Future<void> loadSubjectAttendanceOnly() async {
    final user = authService.currentUser;

    if (user == null || selectedSubjectId == null) return;

    try {
      final Map<String, String> map = {};

      for (final student in students) {
        map[student['firebase_uid'].toString()] = 'Not Marked';
      }

      final attendance = await supabaseService.getBatchAttendanceByDate(
        teacherUid: user.uid,
        subjectId: selectedSubjectId!,
        date: selectedDateDbText,
      );

      for (final item in attendance) {
        map[item['student_uid'].toString()] = item['status'].toString();
      }

      if (!mounted) return;

      setState(() {
        attendanceMap = map;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load subject history: $e')),
      );
    }
  }

  int countStatus(String status) {
    return attendanceMap.values.where((item) => item == status).length;
  }

  int get notMarkedCount {
    final count = students.length -
        countStatus('Present') -
        countStatus('Absent') -
        countStatus('Leave');

    return count < 0 ? 0 : count;
  }

  String get selectedSubjectName {
    if (selectedSubjectId == null) return 'No subject selected';

    final match = subjects
        .where((subject) => subject['id'] == selectedSubjectId)
        .toList();

    if (match.isEmpty) return 'No subject selected';

    return match.first['subject_name']?.toString() ?? 'Subject';
  }

  Color getStatusColor(String status) {
    if (status == 'Present') return Colors.green;
    if (status == 'Absent') return Colors.red;
    if (status == 'Leave') return Colors.orange;
    return Colors.blueGrey;
  }

  Widget dropdown({
    required String value,
    required List<String> items,
    required String label,
    required Function(String?) onChanged,
  }) {
    return Expanded(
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

  Widget filterCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Filter Attendance History',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              dropdown(
                value: selectedDegree,
                items: degrees,
                label: 'Degree',
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => selectedDegree = value);
                  loadHistory();
                },
              ),
              const SizedBox(width: 10),
              dropdown(
                value: selectedSemester,
                items: semesters,
                label: 'Semester',
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => selectedSemester = value);
                  loadHistory();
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
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => selectedAcademicYear = value);
                  loadHistory();
                },
              ),
              const SizedBox(width: 10),
              dropdown(
                value: selectedSection,
                items: sections,
                label: 'Batch',
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => selectedSection = value);
                  loadHistory();
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<int>(
            value: selectedSubjectId,
            decoration: InputDecoration(
              labelText: 'Subject',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
            items: subjects.map((subject) {
              return DropdownMenuItem<int>(
                value: subject['id'] as int,
                child: Text(
                  subject['subject_name']?.toString() ?? 'Subject',
                ),
              );
            }).toList(),
            onChanged: subjects.isEmpty
                ? null
                : (value) async {
                    if (value == null) return;

                    setState(() {
                      selectedSubjectId = value;
                    });

                    await loadSubjectAttendanceOnly();
                  },
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton.icon(
              onPressed: pickDate,
              icon: const Icon(Icons.calendar_month_rounded),
              label: Text('Selected Date: $selectedDateDisplayText'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xff1E3A8A),
                side: const BorderSide(color: Color(0xff1E3A8A)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget statBox({
    required String title,
    required int value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              value.toString(),
              style: TextStyle(
                color: color,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget headerCard() {
    return Container(
      padding: const EdgeInsets.all(18),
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
            'Attendance History',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            selectedDateDisplayText,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            selectedSubjectName,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$selectedDegree • Semester $selectedSemester • $selectedAcademicYear • Batch $selectedSection',
            style: const TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget recordCard(Map<String, dynamic> student) {
    final uid = student['firebase_uid'].toString();
    final name = student['name']?.toString() ?? 'Student';
    final rollNo = student['roll_no']?.toString() ?? '-';
    final status = attendanceMap[uid] ?? 'Not Marked';
    final color = getStatusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: cardDecoration(),
      child: ListTile(
        contentPadding: const EdgeInsets.all(14),
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.12),
          child: Icon(
            status == 'Present'
                ? Icons.check_rounded
                : status == 'Absent'
                    ? Icons.close_rounded
                    : status == 'Leave'
                        ? Icons.event_busy_rounded
                        : Icons.help_outline_rounded,
            color: color,
          ),
        ),
        title: Text(
          name,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text('Roll No: $rollNo'),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(30),
          ),
          child: Text(
            status,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }

  Widget emptyMessage({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: cardDecoration(),
      child: Column(
        children: [
          Icon(
            icon,
            size: 58,
            color: const Color(0xff1E3A8A),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xff6B7280)),
          ),
        ],
      ),
    );
  }

  BoxDecoration cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.045),
          blurRadius: 12,
          offset: const Offset(0, 5),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF4F6FB),
      appBar: AppBar(
        title: const Text('Attendance History'),
        backgroundColor: const Color(0xff1E3A8A),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: loadHistory,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: loadHistory,
              child: ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  headerCard(),
                  const SizedBox(height: 16),
                  filterCard(),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      statBox(
                        title: 'Present',
                        value: countStatus('Present'),
                        color: Colors.green,
                      ),
                      const SizedBox(width: 10),
                      statBox(
                        title: 'Absent',
                        value: countStatus('Absent'),
                        color: Colors.red,
                      ),
                      const SizedBox(width: 10),
                      statBox(
                        title: 'Leave',
                        value: countStatus('Leave'),
                        color: Colors.orange,
                      ),
                      const SizedBox(width: 10),
                      statBox(
                        title: 'Pending',
                        value: notMarkedCount,
                        color: Colors.blueGrey,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (subjects.isEmpty)
                    emptyMessage(
                      icon: Icons.menu_book_outlined,
                      title: 'No subject found',
                      subtitle:
                          'Please add a subject first from Teacher Dashboard.',
                    )
                  else if (students.isEmpty)
                    emptyMessage(
                      icon: Icons.groups_outlined,
                      title: 'No students found',
                      subtitle:
                          'Please add students in this degree, semester, academic year and batch.',
                    )
                  else
                    ...students.map(recordCard),
                ],
              ),
            ),
    );
  }
}
