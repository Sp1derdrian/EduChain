import 'package:flutter/foundation.dart';

import '../../core/network/dio_client.dart';
import '../../core/network/error_message.dart';
import '../../domain/models/api_models.dart';
import '../../domain/repositories/education_repository.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({
    required EducationRepository repository,
    required DioClient dioClient,
  }) : _repository = repository,
       _dioClient = dioClient;

  final EducationRepository _repository;
  final DioClient _dioClient;
  JsonMap? _user;
  bool _loading = false;
  bool _initializing = true;
  String? _error;

  JsonMap? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isAuthenticatedAndReady => !_initializing && isAuthenticated;
  bool get loading => _loading;
  bool get initializing => _initializing;
  String? get error => _error;
  UserProfile? get profile => _user == null ? null : UserProfile(raw: _user!);

  Future<void> initialize() async {
    final token = await _dioClient.readToken();
    if (token == null) {
      _initializing = false;
      notifyListeners();
      return;
    }
    try {
      final response = await _repository.currentUser();
      _user = asJsonMap(response['usuario']);
    } catch (error) {
      _error = errorMessage(error);
    } finally {
      _initializing = false;
      notifyListeners();
    }
  }

  Future<void> login(String email, String password) async {
    _setLoading(true);
    try {
      final response = await _repository.login(email.trim(), password);
      final token = response['token'] as String?;
      if (token == null || token.isEmpty) {
        throw StateError('El backend no devolvió un token de sesión.');
      }
      await _dioClient.saveToken(token);
      _user = asJsonMap(response['usuario']);
      _error = null;
    } catch (error) {
      _error = errorMessage(error);
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> register(JsonMap values) async {
    _setLoading(true);
    try {
      await _repository.register(values);
      _error = null;
    } catch (error) {
      _error = errorMessage(error);
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> updateProfile(JsonMap values) async {
    _setLoading(true);
    try {
      final response = await _repository.updateProfile(values);
      final user = asJsonMap(response['usuario']);
      if (user.isEmpty) {
        throw StateError('El backend no devolvió el perfil actualizado.');
      }
      _user = user;
      _error = null;
    } catch (error) {
      _error = errorMessage(error);
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> logout() async {
    try {
      if (isAuthenticated) await _repository.logout();
    } finally {
      await _dioClient.clearToken();
      _user = null;
      _error = null;
      notifyListeners();
    }
  }

  void handleUnauthorized() {
    _user = null;
    _error = 'La sesión expiró. Inicia sesión nuevamente.';
    notifyListeners();
  }

  void _setLoading(bool value) {
    _loading = value;
    notifyListeners();
  }
}
