import 'package:dio/dio.dart';

import '../../domain/models/api_models.dart';

String errorMessage(Object error) {
  if (error is DioException) {
    final body = asJsonMap(error.response?.data);
    final details = asJsonMap(body['error']);
    final message = details['message'] as String?;
    if (message != null && message.isNotEmpty) return message;
    if (error.message != null && error.message!.isNotEmpty) {
      return error.message!;
    }
  }
  return error.toString();
}
