import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  final SupabaseClient client = Supabase.instance.client;

  int toInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    return int.tryParse(value.toString()) ?? 0;
  }

  Future<void> createStudentProfile({
    required String firebaseUid,
    required String name,
    required String email,
    required String role,
    required String course,
    required String semester,
    required String degree,
    required String batch,
    String? rollNo,
    String? academicYear,
    String? section,
  }) async {
    final finalAcademicYear = academicYear ?? batch;
    final finalSection = section ?? 'A';

    await client.from('students').upsert(
      {
        'firebase_uid': firebaseUid,
        'name': name,
        'email': email,
        'role': role,
        'college_name': 'MLSU University',
        'course': course,
        'semester': semester,
        'degree': degree,
        'academic_year': finalAcademicYear,
        'section': finalSection,

        // Old column compatibility
        'batch': finalSection,

        'roll_no': rollNo ?? '',
      },
      onConflict: 'firebase_uid',
    );
  }

  Future<Map<String, dynamic>?> getUserProfile(String firebaseUid) async {
    final response = await client
        .from('students')
        .select()
        .eq('firebase_uid', firebaseUid)
        .maybeSingle();

    if (response == null) return null;
    return Map<String, dynamic>.from(response);
  }

  Future<void> updateProfileImage({
    required String firebaseUid,
    required String imageUrl,
  }) async {
    await client
        .from('students')
        .update({'profile_image': imageUrl}).eq('firebase_uid', firebaseUid);
  }

  Future<List<Map<String, dynamic>>> getSubjects(String firebaseUid) async {
    final response = await client
        .from('subjects')
        .select()
        .eq('firebase_uid', firebaseUid)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }

  Future<void> addSubject({
    required String firebaseUid,
    required String subjectName,
    required String facultyName,
    String? degree,
    String? semester,
    String? batch,
    String? teacherUid,
    String? academicYear,
    String? section,
  }) async {
    final finalAcademicYear = academicYear ?? '2023-26';
    final finalSection = section ?? batch ?? 'A';

    await client.from('subjects').insert({
      'firebase_uid': firebaseUid,
      'subject_name': subjectName,
      'faculty_name': facultyName,
      'total_classes': 0,
      'present_classes': 0,
      'absent_classes': 0,
      'min_percentage': 75,
      'degree': degree ?? '',
      'semester': semester ?? '',
      'academic_year': finalAcademicYear,
      'section': finalSection,
      'teacher_uid': teacherUid ?? firebaseUid,

      // Old column compatibility
      'batch': finalSection,
    });
  }

  Future<void> addManualStudent({
    required String name,
    required String rollNo,
    required String degree,
    required String semester,
    required String academicYear,
    required String section,
    String email = '',
  }) async {
    final uniqueStudentId =
        'manual_${DateTime.now().millisecondsSinceEpoch}_${rollNo.trim()}';

    await client.from('students').insert({
      'firebase_uid': uniqueStudentId,
      'name': name.trim(),
      'email': email.trim(),
      'role': 'student',
      'college_name': 'MLSU University',
      'course': degree.trim(),
      'degree': degree.trim(),
      'semester': semester.trim(),
      'academic_year': academicYear.trim(),
      'section': section.trim(),
      'roll_no': rollNo.trim(),

      // Old column compatibility
      'batch': section.trim(),
    });
  }

  Future<List<Map<String, dynamic>>> getBatchStudents({
    required String degree,
    required String semester,
    required String academicYear,
    required String section,
  }) async {
    final response = await client
        .from('students')
        .select()
        .eq('role', 'student')
        .eq('degree', degree)
        .eq('semester', semester)
        .eq('academic_year', academicYear)
        .eq('section', section)
        .order('roll_no', ascending: true);

    return List<Map<String, dynamic>>.from(response);
  }

  Future<List<Map<String, dynamic>>> getTeacherSubjects({
    required String teacherUid,
    required String degree,
    required String semester,
    required String academicYear,
    required String section,
  }) async {
    final response = await client
        .from('subjects')
        .select()
        .eq('teacher_uid', teacherUid)
        .eq('degree', degree)
        .eq('semester', semester)
        .eq('academic_year', academicYear)
        .eq('section', section)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }

  Future<void> markTeacherAttendance({
    required String teacherUid,
    required String studentUid,
    required int subjectId,
    required String degree,
    required String semester,
    required String academicYear,
    required String section,
    required String status,
  }) async {
    final today = DateTime.now().toIso8601String().substring(0, 10);

    final existing = await client
        .from('teacher_attendance')
        .select()
        .eq('teacher_uid', teacherUid)
        .eq('student_uid', studentUid)
        .eq('subject_id', subjectId)
        .eq('attendance_date', today)
        .maybeSingle();

    if (existing == null) {
      await client.from('teacher_attendance').insert({
        'teacher_uid': teacherUid,
        'student_uid': studentUid,
        'subject_id': subjectId,
        'degree': degree,
        'semester': semester,
        'academic_year': academicYear,
        'section': section,
        'status': status,
        'attendance_date': today,

        // Old column compatibility
        'batch': section,
      });
    } else {
      await client
          .from('teacher_attendance')
          .update({'status': status}).eq('id', existing['id']);
    }
  }

  Future<List<Map<String, dynamic>>> getTodayBatchAttendance({
    required String teacherUid,
    required int subjectId,
  }) async {
    final today = DateTime.now().toIso8601String().substring(0, 10);

    final response = await client
        .from('teacher_attendance')
        .select()
        .eq('teacher_uid', teacherUid)
        .eq('subject_id', subjectId)
        .eq('attendance_date', today);

    return List<Map<String, dynamic>>.from(response);
  }

  Future<void> markAttendance({
    required String firebaseUid,
    required int subjectId,
    required String status,
  }) async {
    final subject = await client
        .from('subjects')
        .select()
        .eq('id', subjectId)
        .eq('firebase_uid', firebaseUid)
        .single();

    int totalClasses = toInt(subject['total_classes']);
    int presentClasses = toInt(subject['present_classes']);
    int absentClasses = toInt(subject['absent_classes']);

    if (status == 'Present') {
      totalClasses++;
      presentClasses++;
    } else if (status == 'Absent' || status == 'Leave') {
      totalClasses++;
      absentClasses++;
    }

    await client.from('attendance').insert({
      'firebase_uid': firebaseUid,
      'subject_id': subjectId,
      'status': status,
      'note': '',
      'attendance_date': DateTime.now().toIso8601String().substring(0, 10),
    });

    await client
        .from('subjects')
        .update({
          'total_classes': totalClasses,
          'present_classes': presentClasses,
          'absent_classes': absentClasses,
        })
        .eq('id', subjectId)
        .eq('firebase_uid', firebaseUid);
  }

  Future<List<Map<String, dynamic>>> getBatchAttendanceByDate({
    required String teacherUid,
    required int subjectId,
    required String date,
  }) async {
    final response = await client
        .from('teacher_attendance')
        .select()
        .eq('teacher_uid', teacherUid)
        .eq('subject_id', subjectId)
        .eq('attendance_date', date);

    return List<Map<String, dynamic>>.from(response);
  }

  Future<List<Map<String, dynamic>>> getAttendanceHistory({
    required String firebaseUid,
    required int subjectId,
  }) async {
    final response = await client
        .from('attendance')
        .select()
        .eq('firebase_uid', firebaseUid)
        .eq('subject_id', subjectId)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }
}
