import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/school_state.dart';

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

/// Talks to the Java Spring Boot backend.
/// Override the base URL at build/run time:
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8080/api
class ApiService {
  static const String defaultBaseUrl = 'http://10.0.2.2:8080/api';
  final String baseUrl;
  final http.Client _client;
  bool online = true;

  ApiService({String? baseUrl, http.Client? client})
      : baseUrl = baseUrl ??
            const String.fromEnvironment('API_BASE_URL', defaultValue: defaultBaseUrl),
        _client = client ?? http.Client();

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Future<dynamic> send(String method, String path, [Map<String, dynamic>? body]) async {
    try {
      final res = await _client
          .send(http.Request(method, _uri(path))
            ..headers['Content-Type'] = 'application/json'
            ..body = body == null ? '' : jsonEncode(body))
          .timeout(const Duration(seconds: 8));
      final text = await res.stream.bytesToString();
      online = true;
      final decoded = text.isEmpty ? {} : jsonDecode(text);
      if (res.statusCode >= 400) {
        throw ApiException(decoded is Map ? (decoded['error'] ?? 'Request failed') : 'Request failed');
      }
      return decoded;
    } on ApiException {
      rethrow;
    } catch (e) {
      online = false;
      throw ApiException('Cannot reach the Java backend at $baseUrl. Start it and retry.');
    }
  }

  Future<SchoolState> bootstrap() async =>
      SchoolState.fromJson(await send('GET', '/bootstrap') as Map<String, dynamic>);

  Future<SchoolState> login(String email, String password, String otp) async {
    final j = await send('POST', '/login', {
      'email': email,
      'password': password,
      'otp': otp,
    }) as Map<String, dynamic>;
    return SchoolState.fromJson(j['state'] as Map<String, dynamic>);
  }

  Future<SchoolState> _state(String path, [Map<String, dynamic>? body]) async {
    final j = await send('POST', path, body) as Map<String, dynamic>;
    return SchoolState.fromJson(j['state'] as Map<String, dynamic>);
  }

  Future<SchoolState> reset() => _state('/reset');
  Future<SchoolState> scope(String school, String year) =>
      _state('/scope', {'school': school, 'academicYear': year});
  Future<SchoolState> attendance(String id, bool present) =>
      _state('/attendance', {'studentId': id, 'present': present});
  Future<SchoolState> periodAttendance(String id, String code) =>
      _state('/attendance/period', {'studentId': id, 'code': code});
  Future<SchoolState> payFees(String id) => _state('/fees/pay', {'studentId': id});
  Future<SchoolState> leaveDecision(String id, String status) =>
      _state('/leave/$id/decision', {'status': status});
  Future<SchoolState> applyLeave(String person, String date, String reason) =>
      _state('/leave', {'person': person, 'date': date, 'reason': reason});
  Future<SchoolState> declareHoliday(String from, String to, String reason) =>
      _state('/notices/holiday', {'fromDate': from, 'toDate': to, 'reason': reason});
  Future<SchoolState> scanSampleTest() => _state('/scan');
  Future<SchoolState> createRemedial() => _state('/remedial/create');
  Future<SchoolState> sendRemedial() => _state('/remedial/send');
  Future<SchoolState> assignHomework(String title, String dueDate) =>
      _state('/homework', {'title': title, 'dueDate': dueDate});
  Future<SchoolState> submitHomework(String id) => _state('/homework/$id/submit');
  Future<SchoolState> gradeHomework(String id, String grade) =>
      _state('/homework/$id/grade', {'grade': grade});
  Future<SchoolState> publishExam(List<int> marks) =>
      _state('/exams/publish', {'marks': marks});
  Future<SchoolState> nextBus() => _state('/bus/next');
  Future<SchoolState> admit(String name, int stage) =>
      _state('/admissions', {'name': name, 'stage': stage});
  Future<SchoolState> advanceAdmission(int index) => _state('/admissions/$index/advance');
  Future<SchoolState> pricing(int students, int price, int cost) =>
      _state('/pricing', {'studentsCount': students, 'price': price, 'cost': cost});
  Future<SchoolState> subscribe() => _state('/subscription');
  Future<SchoolState> setLanguage(String lang) => _state('/language', {'language': lang});

  Future<Map<String, dynamic>> askSchool(String question) async =>
      await send('POST', '/ask', {'question': question}) as Map<String, dynamic>;

  Future<String> aiDraft(String kind, String prompt, String language,
      [String? context]) async {
    final j = await send('POST', '/ai/draft', {
      'kind': kind,
      'prompt': prompt,
      'language': language,
      if (context != null) 'context': context,
    }) as Map<String, dynamic>;
    return j['draft'].toString();
  }
}
