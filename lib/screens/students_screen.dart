import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class StudentsScreen extends StatefulWidget {
  const StudentsScreen({super.key});

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  final SupabaseClient supabase = Supabase.instance.client;

  bool loading = true;
  List<Map<String, dynamic>> students = [];
  List<Map<String, dynamic>> filteredStudents = [];

  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadStudents();
  }

  Future<void> loadStudents() async {
    final user = supabase.auth.currentUser;

    if (user == null) {
      setState(() => loading = false);
      return;
    }

    try {
      final response = await supabase
          .from('students')
          .select()
          .eq('teacher_id', user.id)
          .order('created_at', ascending: false);

      setState(() {
        students = List<Map<String, dynamic>>.from(response);
        filteredStudents = students;
        loading = false;
      });
    } catch (e) {
      setState(() => loading = false);
      showMessage('Failed to load students: $e');
    }
  }

  void searchStudent(String query) {
    final value = query.toLowerCase().trim();

    setState(() {
      filteredStudents = students.where((student) {
        final name = '${student['name'] ?? ''}'.toLowerCase();
        final roll = '${student['roll_no'] ?? ''}'.toLowerCase();
        final course = '${student['course'] ?? ''}'.toLowerCase();

        return name.contains(value) ||
            roll.contains(value) ||
            course.contains(value);
      }).toList();
    });
  }

  Future<void> deleteStudent(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Student'),
        content: const Text(
          'Are you sure you want to delete this student? Attendance records will also be removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await supabase.from('students').delete().eq('id', id);
      showMessage('Student deleted');
      loadStudents();
    } catch (e) {
      showMessage('Delete failed: $e');
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Widget studentCard(Map<String, dynamic> student) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(14),
        leading: CircleAvatar(
          backgroundColor: const Color(0xff1E3A8A).withOpacity(0.1),
          child: Text(
            '${student['name'] ?? 'S'}'.isNotEmpty
                ? '${student['name']}'[0].toUpperCase()
                : 'S',
            style: const TextStyle(
              color: Color(0xff1E3A8A),
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        title: Text(
          student['name'] ?? 'Unknown',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            'Roll No: ${student['roll_no'] ?? '-'}\n'
            'Course: ${student['course'] ?? '-'} | Sem: ${student['semester'] ?? '-'} | Sec: ${student['section'] ?? '-'}',
          ),
        ),
        isThreeLine: true,
        trailing: IconButton(
          onPressed: () => deleteStudent(student['id']),
          icon: const Icon(Icons.delete_outline, color: Colors.red),
        ),
      ),
    );
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Students'),
        actions: [
          IconButton(
            onPressed: loadStudents,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: loadStudents,
              child: ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  TextField(
                    controller: searchController,
                    onChanged: searchStudent,
                    decoration: const InputDecoration(
                      hintText: 'Search by name, roll no or course',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Total Students: ${filteredStudents.length}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (filteredStudents.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 80),
                      child: Center(
                        child: Text(
                          'No students found',
                          style: TextStyle(color: Color(0xff6B7280)),
                        ),
                      ),
                    )
                  else
                    ...filteredStudents.map(studentCard),
                ],
              ),
            ),
    );
  }
}
