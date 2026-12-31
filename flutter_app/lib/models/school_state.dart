import 'dart:convert';

class Student {
  final String id;
  final String name;
  bool present;
  int due;
  List<int> marks;

  Student({
    required this.id,
    required this.name,
    required this.present,
    required this.due,
    required this.marks,
  });

  factory Student.fromJson(Map<String, dynamic> j) => Student(
        id: j['id'].toString(),
        name: j['name'].toString(),
        present: j['present'] == true,
        due: (j['due'] as num).toInt(),
        marks: (j['marks'] as List).map((e) => (e as num).toInt()).toList(),
      );
}

class HomeworkItem {
  final String id;
  final String title;
  final String dueDate;
  bool submitted;
  String grade;

  HomeworkItem({
    required this.id,
    required this.title,
    required this.dueDate,
    required this.submitted,
    required this.grade,
  });

  factory HomeworkItem.fromJson(Map<String, dynamic> j) => HomeworkItem(
        id: j['id'].toString(),
        title: j['title'].toString(),
        dueDate: j['dueDate'].toString(),
        submitted: j['submitted'] == true,
        grade: (j['grade'] ?? '').toString(),
      );
}

class LeaveRequest {
  final String id;
  final String person;
  final String date;
  final String reason;
  String status;

  LeaveRequest({
    required this.id,
    required this.person,
    required this.date,
    required this.reason,
    required this.status,
  });

  factory LeaveRequest.fromJson(Map<String, dynamic> j) => LeaveRequest(
        id: j['id'].toString(),
        person: j['person'].toString(),
        date: j['date'].toString(),
        reason: (j['reason'] ?? '').toString(),
        status: j['status'].toString(),
      );
}

class SchoolState {
  List<String> roles;
  List<String> topics;
  List<String> stops;
  List<Student> students;
  List<String> notices;
  List<HomeworkItem> homework;
  List<LeaveRequest> leaves;
  List<String> alerts;
  List<String> audit;
  List<int> examMarks;
  bool examPublished;
  bool scanned;
  bool remedialCreated;
  bool remedialSent;
  bool holiday;
  bool subscriptionActive;
  int busIndex;
  int studentsCount;
  int price;
  int cost;
  String language;
  String school;
  String academicYear;
  List<String> applications;
  Map<String, dynamic> org;
  Map<String, String> periodAttendance;
  Map<String, dynamic> stats;
  Map<String, dynamic> flags;
  String storageType;
  String supabaseStorage;
  String storageBucket;

  SchoolState({
    required this.roles,
    required this.topics,
    required this.stops,
    required this.students,
    required this.notices,
    required this.homework,
    required this.leaves,
    required this.alerts,
    required this.audit,
    required this.examMarks,
    required this.examPublished,
    required this.scanned,
    required this.remedialCreated,
    required this.remedialSent,
    required this.holiday,
    required this.subscriptionActive,
    required this.busIndex,
    required this.studentsCount,
    required this.price,
    required this.cost,
    required this.language,
    required this.school,
    required this.academicYear,
    required this.applications,
    required this.org,
    required this.periodAttendance,
    required this.stats,
    this.flags = const {},
    this.storageType = '',
    this.supabaseStorage = '',
    this.storageBucket = '',
  });

  static String _str(Map<String, dynamic> j, String key, [String fallback = '']) =>
      j[key] == null ? fallback : j[key].toString();

  static int _int(Map<String, dynamic> j, String key, [int fallback = 0]) =>
      j[key] == null ? fallback : (j[key] as num).toInt();

  static bool _bool(Map<String, dynamic> j, String key) => j[key] == true;

  static List<String> _strings(Map<String, dynamic> j, String key) =>
      (j[key] as List? ?? []).map((e) => e.toString()).toList();

  factory SchoolState.fromJson(Map<String, dynamic> j) => SchoolState(
        roles: _strings(j, 'roles'),
        topics: _strings(j, 'topics'),
        stops: _strings(j, 'stops'),
        students: (j['students'] as List? ?? [])
            .map((e) => Student.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        notices: _strings(j, 'notices'),
        homework: (j['homework'] as List? ?? [])
            .map((e) => HomeworkItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        leaves: (j['leaves'] as List? ?? [])
            .map((e) => LeaveRequest.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        alerts: _strings(j, 'alerts'),
        audit: _strings(j, 'audit'),
        examMarks: (j['examMarks'] as List? ?? []).map((e) => (e as num).toInt()).toList(),
        examPublished: _bool(j, 'examPublished'),
        scanned: _bool(j, 'scanned'),
        remedialCreated: _bool(j, 'remedialCreated'),
        remedialSent: _bool(j, 'remedialSent'),
        holiday: _bool(j, 'holiday'),
        subscriptionActive: _bool(j, 'subscriptionActive'),
        busIndex: _int(j, 'busIndex'),
        studentsCount: _int(j, 'studentsCount', 500),
        price: _int(j, 'price', 30),
        cost: _int(j, 'cost', 8),
        language: _str(j, 'language', 'English'),
        school: _str(j, 'school', 'Green Valley School'),
        academicYear: _str(j, 'academicYear', '2026-27'),
        applications: _strings(j, 'applications'),
        org: Map<String, dynamic>.from(j['org'] as Map? ?? {}),
        periodAttendance: Map<String, String>.from(
          (j['periodAttendance'] as Map? ?? {}).map((k, v) => MapEntry(k.toString(), v.toString())),
        ),
        stats: Map<String, dynamic>.from(j['stats'] as Map? ?? {}),
        flags: Map<String, dynamic>.from(j['flags'] as Map? ?? {}),
        storageType: _str((j['storage'] as Map? ?? {}).cast<String,dynamic>(), 'type', ''),
        supabaseStorage: _str((j['storage'] as Map? ?? {}).cast<String,dynamic>(), 'supabaseStorage', ''),
        storageBucket: _str((j['storage'] as Map? ?? {}).cast<String,dynamic>(), 'bucket', ''),
      );

  factory SchoolState.fromRawJson(String body) =>
      SchoolState.fromJson(jsonDecode(body) as Map<String, dynamic>);

  List<String> weakTopics(Student s) {
    final out = <String>[];
    for (var i = 0; i < topics.length && i < s.marks.length; i++) {
      if (s.marks[i] < 50) out.add(topics[i]);
    }
    return out;
  }

  int risk(Student s) =>
      (weakTopics(s).length > 1 ? 1 : 0) + (!s.present ? 1 : 0) + (s.due > 0 ? 1 : 0);

  Student? get anu => students.isEmpty ? null : students.first;

  int get presentCount => students.where((s) => s.present).length;
  int get totalDue => students.fold(0, (sum, s) => sum + s.due);

  String inr(num v) => '₹' + v.round().toString().replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (m) => '${m[1]},',
      );

  bool flag(String key) => flags[key] == true;
  int flagInt(String key, [int fallback = 0]) =>
      flags[key] == null ? fallback : (flags[key] as num).toInt();
  String flagStr(String key, [String fallback = '']) =>
      flags[key] == null ? fallback : flags[key].toString();

  bool get hasSampleData =>
      school == 'Green Valley School' && academicYear == '2026-27';
}



