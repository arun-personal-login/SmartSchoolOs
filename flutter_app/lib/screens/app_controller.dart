import 'package:flutter/foundation.dart';
import '../models/school_state.dart';
import '../services/api_service.dart';

/// Shared API/state controller for all role screens.
class AppController extends ChangeNotifier {
  final ApiService api;
  SchoolState state;
  String? message;
  String? error;
  bool busy = false;

  AppController(this.api, this.state);

  Future<bool> run(Future<SchoolState> Function() action, [String? successMessage]) async {
    setState(() { busy = true; error = null; message = null; });
    try {
      final next = await action();
      state = next;
      message = successMessage;
      return true;
    } catch (e) {
      error = e.toString().replaceFirst('ApiException: ', '');
      api.online = false;
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  void notify(String text) {
    message = text;
    notifyListeners();
  }

  void setState(void Function() fn) {
    fn();
    notifyListeners();
  }
}
