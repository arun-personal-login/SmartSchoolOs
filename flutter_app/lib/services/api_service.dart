import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/school_state.dart';

class ApiException implements Exception {
  final String message;
  final int status;
  ApiException(this.message, [this.status = 0]);
  @override
  String toString() => message;
}

class AuthUser {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String role;
  final bool active;
  AuthUser({required this.id, required this.name, required this.email, required this.phone, required this.role, required this.active});
  factory AuthUser.fromJson(Map<String, dynamic> j) => AuthUser(
    id: (j['id'] ?? '').toString(),
    name: (j['name'] ?? '').toString(),
    email: (j['email'] ?? '').toString(),
    phone: (j['phone'] ?? '').toString(),
    role: (j['role'] ?? 'Parent').toString(),
    active: j['active'] != false,
  );
  Map<String, dynamic> toJson() => {'id':id,'name':name,'email':email,'phone':phone,'role':role,'active':active};
}

/// Talks to the Java Spring Boot backend.
/// Override the base URL at build/run time:
///   flutter run --dart-define=API_BASE_URL=https://smartschool-api-427n.onrender.com/api
class ApiService {
  static const String defaultBaseUrl = 'http://10.0.2.2:8080/api';
  final String baseUrl;
  final http.Client _client;
  bool online = true;
  String? token;
  AuthUser? currentUser;

  ApiService({String? baseUrl, http.Client? client})
      : baseUrl = baseUrl ??
            const String.fromEnvironment('API_BASE_URL', defaultValue: defaultBaseUrl),
        _client = client ?? http.Client();

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Future<void> loadSession() async {
    final p = await SharedPreferences.getInstance();
    token = p.getString('auth_token');
    final raw = p.getString('auth_user');
    if (raw != null && raw.isNotEmpty) {
      try { currentUser = AuthUser.fromJson(jsonDecode(raw) as Map<String, dynamic>); } catch (_) {}
    }
  }

  Future<void> saveSession(String t, AuthUser user) async {
    token = t; currentUser = user;
    final p = await SharedPreferences.getInstance();
    await p.setString('auth_token', t);
    await p.setString('auth_user', jsonEncode(user.toJson()));
  }

  Future<void> clearSession() async {
    token = null; currentUser = null;
    final p = await SharedPreferences.getInstance();
    await p.remove('auth_token');
    await p.remove('auth_user');
  }

  Future<dynamic> send(String method, String path, [Map<String, dynamic>? body]) async {
    final bool withAuth = path != '/auth/login' && path != '/auth/register';
    try {
      final req = http.Request(method, _uri(path));
      req.headers['Content-Type'] = 'application/json';
      if (withAuth && token != null && token!.isNotEmpty) {
        req.headers['Authorization'] = 'Bearer $token';
      }
      req.body = body == null ? '' : jsonEncode(body);
      final res = await _client.send(req).timeout(const Duration(seconds: 12));
      final text = await res.stream.bytesToString();
      online = true;
      dynamic decoded;
      try { decoded = text.isEmpty ? {} : jsonDecode(text); } catch (_) { decoded = {'error': text}; }
      if (res.statusCode == 401) {
        await clearSession();
        throw ApiException(decoded is Map ? (decoded['error'] ?? 'Session expired. Please sign in.') : 'Session expired.', 401);
      }
      if (res.statusCode >= 400) {
        throw ApiException(decoded is Map ? (decoded['error'] ?? 'Request failed') : 'Request failed', res.statusCode);
      }
      return decoded;
    } on ApiException {
      rethrow;
    } catch (e) {
      online = false;
      throw ApiException('Cannot reach backend at $baseUrl. $e');
    }
  }

  // ---------- Auth ----------
  Future<AuthUser> login(String email, String password) async {
    final j = await send('POST', '/auth/login', {'email': email, 'password': password}) as Map<String, dynamic>;
    final user = AuthUser.fromJson(j['user'] as Map<String, dynamic>);
    await saveSession(j['token'].toString(), user);
    return user;
  }

  Future<AuthUser> register({required String name, required String email, required String phone, required String password, required String role}) async {
    final j = await send('POST', '/auth/register', {'name':name,'email':email,'phone':phone,'password':password,'role':role}) as Map<String, dynamic>;
    final user = AuthUser.fromJson(j['user'] as Map<String, dynamic>);
    await saveSession(j['token'].toString(), user);
    return user;
  }

  Future<AuthUser> me() async {
    final j = await send('GET', '/auth/me') as Map<String, dynamic>;
    final user = AuthUser.fromJson(j);
    currentUser = user;
    final p = await SharedPreferences.getInstance();
    await p.setString('auth_user', jsonEncode(user.toJson()));
    return user;
  }

  Future<void> changePassword(String currentPassword, String newPassword) async {
    await send('POST', '/auth/change-password', {'currentPassword': currentPassword, 'newPassword': newPassword});
  }

  // ---------- Users (admin) ----------
  Future<List<AuthUser>> listUsers() async {
    final j = await send('GET', '/users') as List;
    return j.map((e) => AuthUser.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<AuthUser> createUser({required String name, required String email, required String phone, required String password, required String role}) async {
    final j = await send('POST', '/users', {'name':name,'email':email,'phone':phone,'password':password,'role':role}) as Map<String, dynamic>;
    return AuthUser.fromJson(j);
  }

  Future<AuthUser> updateUser(String id, {String? name, String? email, String? phone, String? role, bool? active, String? newPassword}) async {
    final body = <String, dynamic>{};
    if (name != null) body['name'] = name;
    if (email != null) body['email'] = email;
    if (phone != null) body['phone'] = phone;
    if (role != null) body['role'] = role;
    if (active != null) body['active'] = active;
    if (newPassword != null && newPassword.isNotEmpty) body['newPassword'] = newPassword;
    final j = await send('PUT', '/users/$id', body) as Map<String, dynamic>;
    return AuthUser.fromJson(j);
  }

  Future<void> deleteUser(String id) async { await send('DELETE', '/users/$id'); }

  // ---------- School state ----------
  Future<SchoolState> bootstrap() async =>
      SchoolState.fromJson(await send('GET', '/bootstrap') as Map<String, dynamic>);

  Future<SchoolState> reset() async => SchoolState.fromJson(await send('POST', '/reset') as Map<String, dynamic>);
  Future<SchoolState> scope(String school, String year) async =>
      SchoolState.fromJson(await send('POST', '/scope', {'school': school, 'academicYear': year}) as Map<String, dynamic>);
  Future<SchoolState> attendance(String id, bool present) async =>
      SchoolState.fromJson(await send('POST', '/attendance', {'studentId': id, 'present': present}) as Map<String, dynamic>);
  Future<SchoolState> periodAttendance(String id, String code) async =>
      SchoolState.fromJson(await send('POST', '/attendance/period', {'studentId': id, 'code': code}) as Map<String, dynamic>);
  Future<SchoolState> payFees(String id) async =>
      SchoolState.fromJson(await send('POST', '/fees/pay', {'studentId': id}) as Map<String, dynamic>);
  Future<SchoolState> leaveDecision(String id, String status) async =>
      SchoolState.fromJson(await send('POST', '/leave/$id/decision', {'status': status}) as Map<String, dynamic>);
  Future<SchoolState> applyLeave(String person, String date, String reason) async =>
      SchoolState.fromJson(await send('POST', '/leave', {'person': person, 'date': date, 'reason': reason}) as Map<String, dynamic>);
  Future<SchoolState> declareHoliday(String from, String to, String reason) async =>
      SchoolState.fromJson(await send('POST', '/notices/holiday', {'fromDate': from, 'toDate': to, 'reason': reason}) as Map<String, dynamic>);
  Future<SchoolState> scanSampleTest() async => SchoolState.fromJson(await send('POST', '/scan') as Map<String, dynamic>);
  Future<SchoolState> createRemedial() async => SchoolState.fromJson(await send('POST', '/remedial/create') as Map<String, dynamic>);
  Future<SchoolState> sendRemedial() async => SchoolState.fromJson(await send('POST', '/remedial/send') as Map<String, dynamic>);
  Future<SchoolState> assignHomework(String title, String dueDate) async =>
      SchoolState.fromJson(await send('POST', '/homework', {'title': title, 'dueDate': dueDate}) as Map<String, dynamic>);
  Future<SchoolState> submitHomework(String id) async => SchoolState.fromJson(await send('POST', '/homework/$id/submit') as Map<String, dynamic>);
  Future<SchoolState> gradeHomework(String id, String grade) async =>
      SchoolState.fromJson(await send('POST', '/homework/$id/grade', {'grade': grade}) as Map<String, dynamic>);
  Future<SchoolState> publishExam(List<int> marks) async =>
      SchoolState.fromJson(await send('POST', '/exams/publish', {'marks': marks}) as Map<String, dynamic>);
  Future<SchoolState> nextBus() async => SchoolState.fromJson(await send('POST', '/bus/next') as Map<String, dynamic>);
  Future<SchoolState> admit(String name, int stage) async =>
      SchoolState.fromJson(await send('POST', '/admissions', {'name': name, 'stage': stage}) as Map<String, dynamic>);
  Future<SchoolState> advanceAdmission(int index) async => SchoolState.fromJson(await send('POST', '/admissions/$index/advance') as Map<String, dynamic>);
  Future<SchoolState> pricing(int students, int price, int cost) async =>
      SchoolState.fromJson(await send('POST', '/pricing', {'studentsCount': students, 'price': price, 'cost': cost}) as Map<String, dynamic>);
  Future<SchoolState> subscribe() async => SchoolState.fromJson(await send('POST', '/subscription') as Map<String, dynamic>);
  Future<SchoolState> setLanguage(String lang) async => SchoolState.fromJson(await send('POST', '/language', {'language': lang}) as Map<String, dynamic>);

  Future<SchoolState> setFlag(String key, [Object? value]) async =>
      SchoolState.fromJson(await send('POST', '/flags', {'key': key, 'value': value ?? true}) as Map<String, dynamic>);
  Future<SchoolState> updateOrg(Map<String, dynamic> org) async =>
      SchoolState.fromJson(await send('POST', '/org', org) as Map<String, dynamic>);
  Future<SchoolState> examSetup(int maxMarks, int weightage) async =>
      SchoolState.fromJson(await send('POST', '/exams/setup', {'maxMarks': maxMarks, 'weightage': weightage}) as Map<String, dynamic>);
  Future<SchoolState> examImport(String csv) async =>
      SchoolState.fromJson(await send('POST', '/exams/import', {'csv': csv}) as Map<String, dynamic>);
  Future<SchoolState> examGrace(String reason, [String? studentName]) async =>
      SchoolState.fromJson(await send('POST', '/exams/grace', {'reason': reason, if (studentName != null) 'studentName': studentName}) as Map<String, dynamic>);
  Future<SchoolState> examLock() async =>
      SchoolState.fromJson(await send('POST', '/exams/lock') as Map<String, dynamic>);
  Future<SchoolState> libraryIssue([String? item]) async =>
      SchoolState.fromJson(await send('POST', '/library/issue', {if (item != null) 'item': item}) as Map<String, dynamic>);
  Future<SchoolState> libraryReturn([String? item]) async =>
      SchoolState.fromJson(await send('POST', '/library/return', {if (item != null) 'item': item}) as Map<String, dynamic>);
  Future<SchoolState> readCircular() async =>
      SchoolState.fromJson(await send('POST', '/circulars/read') as Map<String, dynamic>);
  Future<SchoolState> counterPayment(String reference) async =>
      SchoolState.fromJson(await send('POST', '/counter/payment', {'reference': reference}) as Map<String, dynamic>);
  Future<SchoolState> feeStructure(bool scholarship, bool late) async =>
      SchoolState.fromJson(await send('POST', '/fee-structure', {'scholarship': scholarship, 'lateFee': late}) as Map<String, dynamic>);
  Future<SchoolState> markAllPresent() async =>
      SchoolState.fromJson(await send('POST', '/periods/all-present') as Map<String, dynamic>);
  Future<SchoolState> sendAnnouncement(String text) async =>
      SchoolState.fromJson(await send('POST', '/announcement', {'text': text}) as Map<String, dynamic>);
  Future<SchoolState> bookMeeting(String slot) async =>
      SchoolState.fromJson(await send('POST', '/meetings/book', {'slot': slot}) as Map<String, dynamic>);

  Future<Map<String, dynamic>> askSchool(String question) async =>
      await send('POST', '/ask', {'question': question}) as Map<String, dynamic>;

  Future<String> aiDraft(String kind, String prompt, String language, [String? context]) async {
    final j = await send('POST', '/ai/draft', {
      'kind': kind, 'prompt': prompt, 'language': language,
      if (context != null) 'context': context,
    }) as Map<String, dynamic>;
    return j['draft'].toString();
  }
}

