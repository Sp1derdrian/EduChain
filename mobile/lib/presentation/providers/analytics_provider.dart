import 'package:flutter/foundation.dart';

import '../../domain/models/api_models.dart';
import '../../domain/repositories/education_repository.dart';

class AnalyticsProvider extends ChangeNotifier {
  AnalyticsProvider(this._repository);

  final EducationRepository _repository;
  JsonMap _data = {};
  bool _loading = false;
  String? _error;

  JsonMap get data => Map.unmodifiable(_data);
  bool get loading => _loading;
  String? get error => _error;

  Future<void> load({required bool student}) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _data = student
          ? await _repository.getStudentAnalytics()
          : await _repository.getAdminAnalytics();
    } catch (error) {
      _error = error.toString();
      rethrow;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}
