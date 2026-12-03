import 'package:flutter/foundation.dart';

import '../../domain/models/api_models.dart';
import '../../domain/repositories/education_repository.dart';

class CoursesProvider extends ChangeNotifier {
  CoursesProvider(this._repository);

  final EducationRepository _repository;
  List<CourseOffer> _offers = [];
  List<EnrollmentRecord> _enrollments = [];
  bool _loading = false;
  String? _error;

  List<CourseOffer> get offers => List.unmodifiable(_offers);
  List<EnrollmentRecord> get enrollments => List.unmodifiable(_enrollments);
  bool get loading => _loading;
  String? get error => _error;

  Future<void> loadOffers({
    int? countryId,
    int? languageId,
    String? level,
  }) async {
    _setLoading(true);
    try {
      final data = await _repository.getOffers(
        countryId: countryId,
        languageId: languageId,
        level: level,
      );
      _offers = data.map((item) => CourseOffer(raw: item)).toList();
      _error = null;
    } catch (error) {
      _error = error.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<CourseOffer> loadOfferDetail(int id) async =>
      CourseOffer(raw: await _repository.getOfferDetail(id));

  Future<void> loadMyCourses() async {
    _setLoading(true);
    try {
      final data = await _repository.getMyCourses();
      _enrollments = data.map((item) => EnrollmentRecord(raw: item)).toList();
      _error = null;
    } catch (error) {
      _error = error.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<JsonMap> submitActivity(
    int enrollmentId, {
    required int activityId,
    String? response,
    Uint8List? fileBytes,
    String? fileName,
  }) async {
    final result = await _repository.submitActivity(
      enrollmentId,
      activityId: activityId,
      response: response,
      fileBytes: fileBytes,
      fileName: fileName,
    );
    await loadMyCourses();
    return result;
  }

  Future<JsonMap> enroll(int offerId, JsonMap payment) =>
      _repository.enroll(offerId, payment);

  void _setLoading(bool value) {
    _loading = value;
    notifyListeners();
  }
}
