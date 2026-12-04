import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../domain/models/api_models.dart';

class ApiDataSource {
  ApiDataSource(this._dio);

  final Dio _dio;

  dynamic _data(Response<dynamic> response) {
    final body = asJsonMap(response.data);
    if (body['success'] == false) {
      final error = asJsonMap(body['error']);
      throw DioException(
        requestOptions: response.requestOptions,
        response: response,
        message: error['message'] as String? ?? 'La solicitud no se completó.',
      );
    }
    return body['data'];
  }

  Future<JsonMap> _map(Future<Response<dynamic>> request) async =>
      asJsonMap(_data(await request));

  Future<List<JsonMap>> _list(Future<Response<dynamic>> request) async =>
      asJsonList(_data(await request));

  Future<JsonMap> login(String email, String password) async => _map(
    _dio.post('/auth/login', data: {'email': email, 'password': password}),
  );

  Future<JsonMap> register(JsonMap values) async =>
      _map(_dio.post('/auth/register', data: values));

  Future<void> logout() async {
    await _dio.post('/auth/logout');
  }

  Future<JsonMap> currentUser() async => _map(_dio.get('/auth/me'));

  Future<JsonMap> updateProfile(JsonMap values) async =>
      _map(_dio.patch('/auth/me', data: values));

  Future<List<JsonMap>> getLanguages() async =>
      _list(_dio.get('/catalogos/idiomas'));

  Future<List<JsonMap>> getCountries() async =>
      _list(_dio.get('/catalogos/paises'));

  Future<List<JsonMap>> getInstitutions() async =>
      _list(_dio.get('/catalogos/instituciones'));

  Future<void> updatePreferredLanguage(int languageId) async {
    await _dio.patch('/auth/idioma', data: {'idioma_preferido_id': languageId});
  }

  Future<List<JsonMap>> getOffers({
    int? countryId,
    int? languageId,
    String? level,
  }) async {
    final query = <String, dynamic>{};
    if (countryId != null) query['pais_id'] = countryId;
    if (languageId != null) query['idioma_id'] = languageId;
    if (level != null && level.isNotEmpty) query['nivel'] = level;
    return _list(_dio.get('/ofertas', queryParameters: query));
  }

  Future<JsonMap> getOfferDetail(int id) async =>
      _map(_dio.get('/ofertas/$id'));

  Future<JsonMap> getCourseEditor(int courseId) async =>
      _map(_dio.get('/cursos/$courseId/editor'));

  Future<JsonMap> updateCompleteCourse(int courseId, JsonMap values) async =>
      _map(_dio.put('/cursos/$courseId/completo', data: values));

  Future<JsonMap> enroll(int offerId, JsonMap payment) async => _map(
    _dio.post(
      '/inscripciones',
      data: {'oferta_curso_id': offerId, 'pago': payment},
    ),
  );

  Future<List<JsonMap>> getMyCourses() async =>
      _list(_dio.get('/inscripciones/mis-cursos'));

  Future<List<JsonMap>> getInstructorDeliveries() async =>
      _list(_dio.get('/instructor/entregas'));

  Future<JsonMap> gradeDelivery(
    int id, {
    required num score,
    String? feedback,
  }) async => _map(
    _dio.patch(
      '/instructor/entregas/$id/calificar',
      data: {'puntaje_obtenido': score, 'retroalimentacion': feedback},
    ),
  );

  Future<JsonMap> createCompleteCourse(JsonMap values) async =>
      _map(_dio.post('/cursos/completo', data: values));

  Future<JsonMap> submitActivity(
    int enrollmentId, {
    required int activityId,
    String? response,
    Uint8List? fileBytes,
    String? fileName,
  }) async {
    final path = '/inscripciones/$enrollmentId/entregas';
    if (fileBytes == null) {
      return _map(
        _dio.post(
          path,
          data: {
            'actividad_id': activityId,
            if (response != null && response.isNotEmpty)
              'respuesta_texto': response,
          },
        ),
      );
    }
    if (fileName == null || fileName.isEmpty) {
      throw ArgumentError.value(
        fileName,
        'fileName',
        'Required with fileBytes',
      );
    }
    final form = FormData.fromMap({
      'actividad_id': activityId.toString(),
      if (response != null && response.isNotEmpty) 'respuesta_texto': response,
      'file': MultipartFile.fromBytes(fileBytes, filename: fileName),
    });
    return _map(_dio.post(path, data: form));
  }

  Future<JsonMap> issueCertificate(int enrollmentId) async =>
      _map(_dio.post('/certificados/emitir/$enrollmentId'));

  Future<List<JsonMap>> getMyCertificates() async =>
      _list(_dio.get('/certificados/mis-certificados'));

  Future<JsonMap> verifyCertificate(String number) async =>
      _map(_dio.get('/certificados/verificar/${Uri.encodeComponent(number)}'));

  Future<JsonMap> getStudentAnalytics() async =>
      _map(_dio.get('/analytics/estudiante'));

  Future<JsonMap> getAdminAnalytics() async =>
      _map(_dio.get('/analytics/admin'));
}
