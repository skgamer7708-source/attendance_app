import 'package:flutter/material.dart';
import '../services/firebase_auth_service.dart';
import '../services/supabase_service.dart';

class SubjectDetailScreen extends StatefulWidget {
  final Map<String, dynamic> subject;

  const SubjectDetailScreen({
    super.key,
    required this.subject,
  });

  @override
  State<SubjectDetailScreen> createState() => _SubjectDetailScreenState();
}

class _SubjectDetailScreenState extends State<SubjectDetailScreen> {
  final FirebaseAuthService authService = FirebaseAuthService();
  final SupabaseService supabaseService = SupabaseService();

  bool isLoading = false;
  List<Map<String, dynamic>> history = [];

  int get subjectId => widget.subject['id'] as int;

  int toInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    return int.tryParse(value.toString()) ?? 0;
  }

  int get present => toInt(widget.subject['present_classes']);
  int get absent => toInt(widget.subject['absent_classes']);
  int get total => toInt(widget.subject['total_classes']);

  double get percentage {
    if (total == 0) return 0;
    return (present / total) * 100;
  }

  @override
  void initState() {
    super.initState();
    loadHistory();
  }

  Future<void> loadHistory() async {
    final user = authService.currentUser;
    if (user == null) return;

    try {
      final data = await supabaseService.getAttendanceHistory(
        firebaseUid: user.uid,
        subjectId: subjectId,
      );

      if (!mounted) return;

      setState(() {
        history = data;
      });
    } catch (e) {
      showMessage(e.toString());
    }
  }

  Future<void> mark(String status) async {
    final user = authService.currentUser;

    if (user == null) {
      showMessage('User not logged in');
      return;
    }

    setState(() => isLoading = true);

    try {
      await supabaseService.markAttendance(
        firebaseUid: user.uid,
        subjectId: subjectId,
        status: status,
      );

      if (!mounted) return;

      showMessage('$status marked successfully');

      Navigator.pop(context, true);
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

  Color statusColor() {
    if (percentage >= 75) return Colors.green;
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    final subjectName = widget.subject['subject_name']?.toString() ?? 'Subject';
    final facultyName = widget.subject['faculty_name']?.toString() ?? '';

    return Scaffold(
      backgroundColor: const Color(0xffF6F7FB),
      appBar: AppBar(
        title: Text(subjectName),
        centerTitle: true,
        backgroundColor: const Color(0xffF6F7FB),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xff3457D5),
                  Color(0xff7B2FF7),
                ],
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  subjectName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (facultyName.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    facultyName,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 15,
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                Text(
                  '${percentage.toStringAsFixed(1)}%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 45,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text(
                  'Attendance Percentage',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: infoCard('Present', present.toString(), Colors.green),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: infoCard('Absent', absent.toString(), Colors.red),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: infoCard('Total', total.toString(), Colors.blue),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'Mark Attendance',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: markButton(
                  title: 'Present',
                  icon: Icons.check_circle,
                  color: Colors.green,
                  onTap: () => mark('Present'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: markButton(
                  title: 'Absent',
                  icon: Icons.cancel,
                  color: Colors.red,
                  onTap: () => mark('Absent'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: markButton(
                  title: 'Leave',
                  icon: Icons.event_busy,
                  color: Colors.orange,
                  onTap: () => mark('Leave'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: markButton(
                  title: 'Cancelled',
                  icon: Icons.remove_circle,
                  color: Colors.grey,
                  onTap: () => mark('Cancelled'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 26),
          Text(
            percentage >= 75
                ? 'Status: Safe Attendance'
                : 'Status: Low Attendance',
            style: TextStyle(
              color: statusColor(),
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Recent Attendance',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          if (history.isEmpty)
            const Text(
              'No attendance marked yet.',
              style: TextStyle(color: Colors.black54),
            )
          else
            ...history.map((item) {
              return Card(
                child: ListTile(
                  leading: Icon(
                    item['status'] == 'Present'
                        ? Icons.check_circle
                        : Icons.cancel,
                    color:
                        item['status'] == 'Present' ? Colors.green : Colors.red,
                  ),
                  title: Text(item['status'].toString()),
                  subtitle: Text(
                    item['attendance_date']?.toString() ?? '',
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget infoCard(String title, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            style: const TextStyle(color: Colors.black54),
          ),
        ],
      ),
    );
  }

  Widget markButton({
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      height: 55,
      child: ElevatedButton.icon(
        onPressed: isLoading ? null : onTap,
        icon: Icon(icon),
        label: Text(title),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}
