import 'dart:typed_data';

import '../models/api_models.dart';

abstract class EducationRepository {
  Future<JsonMap> login(String email, String password);
  Future<JsonMap> register(JsonMap values);
  Future<void> logout();
  Future<JsonMap> currentUser();
  Future<JsonMap> updateProfile(JsonMap values);
  Future<List<JsonMap>> getLanguages();
  Future<List<JsonMap>> getCountries();
  Future<List<JsonMap>> getInstitutions();
  Future<void> updatePreferredLanguage(int languageId);
  Future<List<JsonMap>> getOffers({
    int? countryId,
    int? languageId,
    String? level,
  });
  Future<JsonMap> getOfferDetail(int id);
  Future<JsonMap> getCourseEditor(int courseId);
  Future<JsonMap> updateCompleteCourse(int courseId, JsonMap values);
  Future<JsonMap> enroll(int offerId, JsonMap payment);
  Future<List<JsonMap>> getMyCourses();
  Future<List<JsonMap>> getInstructorDeliveries();
  Future<JsonMap> gradeDelivery(int id, {required num score, String? feedback});
  Future<JsonMap> createCompleteCourse(JsonMap values);
  Future<JsonMap> submitActivity(
    int enrollmentId, {
    required int activityId,
    String? response,
    Uint8List? fileBytes,
    String? fileName,
  });
  Future<JsonMap> issueCertificate(int enrollmentId);
  Future<List<JsonMap>> getMyCertificates();
  Future<JsonMap> verifyCertificate(String number);
  Future<JsonMap> getStudentAnalytics();
  Future<JsonMap> getAdminAnalytics();
}
