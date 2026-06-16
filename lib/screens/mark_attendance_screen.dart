import 'package:flutter/material.dart';

import '../services/firebase_auth_service.dart';
import '../services/supabase_service.dart';

class MarkAttendanceScreen extends StatefulWidget {
  final Map<String, dynamic> profile;

  const MarkAttendanceScreen({
    super.key,
    this.profile = const {},
  });

  @override
  State<MarkAttendanceScreen> createState() => _MarkAttendanceScreenState();
}

class _MarkAttendanceScreenState extends State<MarkAttendanceScreen> {
  final FirebaseAuthService authService = FirebaseAuthService();
  final SupabaseService supabaseService = SupabaseService();

  bool loading = true;
  bool saving = false;

  String selectedDegree = 'BCA';
  String selectedSemester = '1';
  String selectedAcademicYear = '2023-26';
  String selectedSection = 'A';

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
  Map<String, String> attendanceStatus = {};

  int? selectedSubjectId;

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
    return value.trim().isEmpty ? defaultValue : value;
  }

  Future<void> loadData() async {
    final user = authService.currentUser;

    if (user == null) {
      setState(() => loading = false);
      return;
    }

    setState(() => loading = true);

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

      final Map<String, String> statusMap = {};

      for (final student in loadedStudents) {
        statusMap[student['firebase_uid'].toString()] = 'Not Marked';
      }

      if (subjectId != null) {
        final todayAttendance = await supabaseService.getTodayBatchAttendance(
          teacherUid: user.uid,
          subjectId: subjectId,
        );

        for (final item in todayAttendance) {
          statusMap[item['student_uid'].toString()] = item['status'].toString();
        }
      }

      if (!mounted) return;

      setState(() {
        students = loadedStudents;
        subjects = loadedSubjects;
        selectedSubjectId = subjectId;
        attendanceStatus = statusMap;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => loading = false);
      showMessage('Failed to load attendance: $e');
    }
  }

  Future<void> loadTodayAttendanceOnly() async {
    final user = authService.currentUser;

    if (user == null || selectedSubjectId == null) return;

    try {
      final todayAttendance = await supabaseService.getTodayBatchAttendance(
        teacherUid: user.uid,
        subjectId: selectedSubjectId!,
      );

      final Map<String, String> statusMap = {};

      for (final student in students) {
        statusMap[student['firebase_uid'].toString()] = 'Not Marked';
      }

      for (final item in todayAttendance) {
        statusMap[item['student_uid'].toString()] = item['status'].toString();
      }

      if (!mounted) return;

      setState(() {
        attendanceStatus = statusMap;
      });
    } catch (e) {
      if (!mounted) return;
      showMessage('Failed to load today attendance: $e');
    }
  }

  Future<void> markAttendance({
    required String studentUid,
    required String status,
  }) async {
    final user = authService.currentUser;

    if (user == null) {
      showMessage('User not logged in');
      return;
    }

    if (selectedSubjectId == null) {
      showMessage('Please add/select subject first');
      return;
    }

    setState(() {
      attendanceStatus[studentUid] = status;
    });

    try {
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
    } catch (e) {
      if (!mounted) return;
      showMessage('Failed to mark attendance: $e');
    }
  }

  Future<void> markAllPresent() async {
    if (students.isEmpty) return;

    if (selectedSubjectId == null) {
      showMessage('Please add/select subject first');
      return;
    }

    setState(() => saving = true);

    try {
      for (final student in students) {
        await markAttendance(
          studentUid: student['firebase_uid'].toString(),
          status: 'Present',
        );
      }

      showMessage('All students marked present');
    } catch (e) {
      showMessage('Failed to mark all present: $e');
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  int countStatus(String status) {
    return attendanceStatus.values.where((item) => item == status).length;
  }

  int get notMarkedCount {
    final count = students.length -
        countStatus('Present') -
        countStatus('Absent') -
        countStatus('Leave');

    return count < 0 ? 0 : count;
  }

  double get presentPercentage {
    if (students.isEmpty) return 0;
    return (countStatus('Present') / students.length) * 100;
  }

  String get selectedSubjectName {
    if (selectedSubjectId == null) return 'No subject selected';

    final match = subjects.where((s) => s['id'] == selectedSubjectId).toList();

    if (match.isEmpty) return 'No subject selected';

    return match.first['subject_name']?.toString() ?? 'Subject';
  }

  Color statusColor(String status) {
    if (status == 'Present') return Colors.green;
    if (status == 'Absent') return Colors.red;
    if (status == 'Leave') return Colors.orange;
    return Colors.blueGrey;
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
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

  Widget summaryBox({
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

  Widget filterCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Class & Subject Selection',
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
                  loadData();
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
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => selectedAcademicYear = value);
                  loadData();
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
                  loadData();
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

                    await loadTodayAttendanceOnly();
                  },
          ),
        ],
      ),
    );
  }

  Widget headerCard() {
    return Container(
      padding: const EdgeInsets.all(20),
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
            'Today Attendance',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${presentPercentage.toStringAsFixed(1)}%',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 38,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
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

  Widget studentAttendanceCard(Map<String, dynamic> student) {
    final uid = student['firebase_uid'].toString();
    final name = student['name']?.toString() ?? 'Student';
    final rollNo = student['roll_no']?.toString() ?? '-';
    final status = attendanceStatus[uid] ?? 'Not Marked';
    final color = statusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: const Color(0xff1E3A8A).withOpacity(0.08),
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : 'S',
                  style: const TextStyle(
                    color: Color(0xff1E3A8A),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      'Roll No: $rollNo',
                      style: const TextStyle(color: Color(0xff6B7280)),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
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
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              attendanceButton(uid, 'Present', status),
              const SizedBox(width: 8),
              attendanceButton(uid, 'Absent', status),
              const SizedBox(width: 8),
              attendanceButton(uid, 'Leave', status),
            ],
          ),
        ],
      ),
    );
  }

  Widget attendanceButton(
    String studentUid,
    String buttonStatus,
    String currentStatus,
  ) {
    final selected = buttonStatus == currentStatus;
    final color = statusColor(buttonStatus);

    return Expanded(
      child: InkWell(
        onTap: selectedSubjectId == null
            ? null
            : () => markAttendance(
                  studentUid: studentUid,
                  status: buttonStatus,
                ),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? color : color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            buttonStatus,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? Colors.white : color,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
        ),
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

  @override
  Widget build(BuildContext context) {
    final canMarkAll =
        !saving && selectedSubjectId != null && students.isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xffF4F6FB),
      appBar: AppBar(
        title: const Text('Mark Attendance'),
        backgroundColor: const Color(0xff1E3A8A),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: loadData,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: 54,
          child: ElevatedButton.icon(
            onPressed: canMarkAll ? markAllPresent : null,
            icon: saving
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.done_all_rounded),
            label: Text(saving ? 'Saving...' : 'Mark All Present'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xff1E3A8A),
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.grey.shade300,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: loadData,
              child: ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  headerCard(),
                  const SizedBox(height: 16),
                  filterCard(),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      summaryBox(
                        title: 'Present',
                        value: countStatus('Present'),
                        color: Colors.green,
                      ),
                      const SizedBox(width: 10),
                      summaryBox(
                        title: 'Absent',
                        value: countStatus('Absent'),
                        color: Colors.red,
                      ),
                      const SizedBox(width: 10),
                      summaryBox(
                        title: 'Leave',
                        value: countStatus('Leave'),
                        color: Colors.orange,
                      ),
                      const SizedBox(width: 10),
                      summaryBox(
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
                    ...students.map(studentAttendanceCard),
                  const SizedBox(height: 90),
                ],
              ),
            ),
    );
  }
}
