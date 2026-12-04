import '../datasources/api_data_source.dart';

import 'dart:typed_data';

import '../../domain/models/api_models.dart';
import '../../domain/repositories/education_repository.dart';

class EducationRepositoryImpl implements EducationRepository {
  EducationRepositoryImpl(this._dataSource);

  final ApiDataSource _dataSource;

  @override
  Future<JsonMap> login(String email, String password) =>
      _dataSource.login(email, password);

  @override
  Future<JsonMap> register(JsonMap values) => _dataSource.register(values);

  @override
  Future<void> logout() => _dataSource.logout();

  @override
  Future<JsonMap> currentUser() => _dataSource.currentUser();

  @override
  Future<JsonMap> updateProfile(JsonMap values) =>
      _dataSource.updateProfile(values);

  @override
  Future<List<JsonMap>> getLanguages() => _dataSource.getLanguages();

  @override
  Future<List<JsonMap>> getCountries() => _dataSource.getCountries();

  @override
  Future<List<JsonMap>> getInstitutions() => _dataSource.getInstitutions();

  @override
  Future<void> updatePreferredLanguage(int languageId) =>
      _dataSource.updatePreferredLanguage(languageId);

  @override
  Future<List<JsonMap>> getOffers({
    int? countryId,
    int? languageId,
    String? level,
  }) => _dataSource.getOffers(
    countryId: countryId,
    languageId: languageId,
    level: level,
  );

  @override
  Future<JsonMap> getOfferDetail(int id) => _dataSource.getOfferDetail(id);

  @override
  Future<JsonMap> getCourseEditor(int courseId) =>
      _dataSource.getCourseEditor(courseId);

  @override
  Future<JsonMap> updateCompleteCourse(int courseId, JsonMap values) =>
      _dataSource.updateCompleteCourse(courseId, values);

  @override
  Future<JsonMap> enroll(int offerId, JsonMap payment) =>
      _dataSource.enroll(offerId, payment);

  @override
  Future<List<JsonMap>> getMyCourses() => _dataSource.getMyCourses();

  @override
  Future<List<JsonMap>> getInstructorDeliveries() =>
      _dataSource.getInstructorDeliveries();

  @override
  Future<JsonMap> gradeDelivery(
    int id, {
    required num score,
    String? feedback,
  }) => _dataSource.gradeDelivery(id, score: score, feedback: feedback);

  @override
  Future<JsonMap> createCompleteCourse(JsonMap values) =>
      _dataSource.createCompleteCourse(values);

  @override
  Future<JsonMap> submitActivity(
    int enrollmentId, {
    required int activityId,
    String? response,
    Uint8List? fileBytes,
    String? fileName,
  }) => _dataSource.submitActivity(
    enrollmentId,
    activityId: activityId,
    response: response,
    fileBytes: fileBytes,
    fileName: fileName,
  );

  @override
  Future<JsonMap> issueCertificate(int enrollmentId) =>
      _dataSource.issueCertificate(enrollmentId);

  @override
  Future<List<JsonMap>> getMyCertificates() => _dataSource.getMyCertificates();

  @override
  Future<JsonMap> verifyCertificate(String number) =>
      _dataSource.verifyCertificate(number);

  @override
  Future<JsonMap> getStudentAnalytics() => _dataSource.getStudentAnalytics();

  @override
  Future<JsonMap> getAdminAnalytics() => _dataSource.getAdminAnalytics();
}
