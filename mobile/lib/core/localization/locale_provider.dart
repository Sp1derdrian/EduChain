import 'package:flutter/material.dart';

import '../../domain/models/api_models.dart';
import '../../domain/repositories/education_repository.dart';

class LocaleProvider extends ChangeNotifier {
  LocaleProvider({required EducationRepository repository})
    : _repository = repository;

  final EducationRepository _repository;
  Locale _locale = const Locale('es');
  List<JsonMap> _languages = [];
  String? _error;
  JsonMap? _lastUser;
  bool _hasAuthState = false;

  Locale get locale => _locale;
  List<JsonMap> get languages => List.unmodifiable(_languages);
  String? get error => _error;

  void syncFromUser(JsonMap? user, {bool force = false}) {
    _hasAuthState = true;
    if (!force && identical(user, _lastUser)) return;
    _lastUser = user;
    final preferredId = (user?['idioma_preferido_id'] as num?)?.toInt();
    if (preferredId == null) return;
    for (final language in _languages) {
      if (language['id'] == preferredId) {
        final code = language['codigo_iso'] as String?;
        if (code != null &&
            _supportedCodes.contains(code) &&
            _locale.languageCode != code) {
          _locale = Locale(code);
          notifyListeners();
        }
        return;
      }
    }
  }

  Future<void> initialize({JsonMap? user}) async {
    try {
      _languages = await _repository.getLanguages();
      syncFromUser(_hasAuthState ? _lastUser : user, force: true);
      _error = null;
    } catch (error) {
      _error = error.toString();
    }
    notifyListeners();
  }

  static const _supportedCodes = {'es', 'en', 'fr', 'pt'};

  Future<void> setLanguage(String code, {required bool isAuthenticated}) async {
    if (!_supportedCodes.contains(code)) {
      throw ArgumentError.value(code, 'code', 'Idioma no soportado.');
    }
    JsonMap? language;
    for (final item in _languages) {
      if (item['codigo_iso'] == code) {
        language = item;
        break;
      }
    }
    if (isAuthenticated && language == null) {
      throw StateError(
        'No se pudo encontrar el idioma en el catálogo del backend.',
      );
    }
    if (isAuthenticated) {
      await _repository.updatePreferredLanguage(language!['id'] as int);
    }
    _locale = Locale(code);
    _error = null;
    notifyListeners();
  }
}
