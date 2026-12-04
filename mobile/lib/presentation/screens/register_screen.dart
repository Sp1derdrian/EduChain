import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_localizations.dart';
import '../../domain/models/api_models.dart';
import '../../domain/repositories/education_repository.dart';
import '../providers/auth_provider.dart';
import '../widgets/async_state.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _surname = TextEditingController();
  final _phone = TextEditingController();
  final _gender = TextEditingController();
  final _educationLevel = TextEditingController();
  final _occupation = TextEditingController();
  final _interests = TextEditingController();
  final _specialty = TextEditingController();
  final _biography = TextEditingController();
  final _curriculumUrl = TextEditingController();
  List<JsonMap> _countries = [];
  List<JsonMap> _languages = [];
  int? _countryId;
  int? _languageId;
  DateTime? _birthDate;
  String _profileType = 'Estudiante';
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCatalogs();
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    _surname.dispose();
    _phone.dispose();
    _gender.dispose();
    _educationLevel.dispose();
    _occupation.dispose();
    _interests.dispose();
    _specialty.dispose();
    _biography.dispose();
    _curriculumUrl.dispose();
    super.dispose();
  }

  Future<void> _loadCatalogs() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repository = context.read<EducationRepository>();
      final results = await Future.wait([
        repository.getCountries(),
        repository.getLanguages(),
      ]);
      if (!mounted) return;
      setState(() {
        _countries = results[0];
        _languages = results[1];
        if (_countryId == null && _countries.isNotEmpty) {
          _countryId = (_countries.first['id'] as num).toInt();
        }
        if (_languageId == null) {
          for (final language in _languages) {
            if (language['codigo_iso'] == 'es') {
              _languageId = (language['id'] as num).toInt();
              break;
            }
          }
          if (_languageId == null && _languages.isNotEmpty) {
            _languageId = (_languages.first['id'] as num).toInt();
          }
        }
      });
    } catch (error) {
      if (mounted) setState(() => _error = readableError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_countryId == null || _languageId == null) {
      setState(
        () =>
            _error = AppLocalizations.of(context).text('chooseCountryLanguage'),
      );
      return;
    }
    try {
      await context.read<AuthProvider>().register({
        'email': _email.text.trim(),
        'password': _password.text,
        'nombre': _name.text.trim(),
        'apellido': _surname.text.trim(),
        'pais_residencia_id': _countryId,
        'idioma_preferido_id': _languageId,
        'tipo_perfil': _profileType,
        'telefono': _phone.text.trim(),
        'fecha_nacimiento': _birthDate == null
            ? null
            : _birthDate!.toIso8601String().split('T').first,
        'genero': _gender.text.trim(),
        if (_profileType == 'Estudiante') ...{
          'nivel_educativo': _educationLevel.text.trim(),
          'ocupacion': _occupation.text.trim(),
          'intereses': _interests.text.trim(),
        },
        if (_profileType == 'Instructor') ...{
          'especialidad': _specialty.text.trim(),
          'biografia': _biography.text.trim(),
          'curriculum_url': _curriculumUrl.text.trim(),
        },
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).text('registrationSuccess'),
          ),
        ),
      );
      Navigator.of(context).pop();
    } catch (error) {
      if (mounted) setState(() => _error = readableError(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.text('register'))),
      body: _loading
          ? const LoadingView()
          : _error != null && (_countries.isEmpty || _languages.isEmpty)
          ? ErrorView(message: _error!, onRetry: _loadCatalogs)
          : Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _name,
                          maxLength: 100,
                          decoration: InputDecoration(
                            labelText: strings.text('name'),
                          ),
                          validator: _required,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _surname,
                          maxLength: 100,
                          decoration: InputDecoration(
                            labelText: strings.text('surname'),
                          ),
                          validator: _required,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          maxLength: 150,
                          decoration: InputDecoration(
                            labelText: strings.text('email'),
                          ),
                          validator: (value) =>
                              value == null || !value.contains('@')
                              ? strings.text('invalidEmail')
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _password,
                          obscureText: true,
                          decoration: InputDecoration(
                            labelText: strings.text('password'),
                          ),
                          validator: (value) =>
                              value == null || value.length < 8
                              ? strings.text('minPassword')
                              : null,
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          value: _profileType,
                          decoration: InputDecoration(
                            labelText: strings.text('profile'),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'Estudiante',
                              child: Text('Estudiante'),
                            ),
                            DropdownMenuItem(
                              value: 'Instructor',
                              child: Text('Instructor'),
                            ),
                          ],
                          onChanged: (value) => setState(
                            () => _profileType = value ?? 'Estudiante',
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<int>(
                          value: _countryId,
                          decoration: InputDecoration(
                            labelText: strings.text('country'),
                          ),
                          items: _countries
                              .map(
                                (item) => DropdownMenuItem(
                                  value: (item['id'] as num).toInt(),
                                  child: Text(item['nombre'] as String),
                                ),
                              )
                              .toList(),
                          onChanged: (value) =>
                              setState(() => _countryId = value),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<int>(
                          value: _languageId,
                          decoration: InputDecoration(
                            labelText: strings.text('language'),
                          ),
                          items: _languages
                              .map(
                                (item) => DropdownMenuItem(
                                  value: (item['id'] as num).toInt(),
                                  child: Text(item['nombre'] as String),
                                ),
                              )
                              .toList(),
                          onChanged: (value) =>
                              setState(() => _languageId = value),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _phone,
                          keyboardType: TextInputType.phone,
                          maxLength: 30,
                          decoration: InputDecoration(
                            labelText: _optionalLabel(strings, 'phone'),
                          ),
                        ),
                        const SizedBox(height: 12),
                        InkWell(
                          onTap: _selectBirthDate,
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: _optionalLabel(strings, 'birthDate'),
                              suffixIcon: const Icon(Icons.calendar_month),
                            ),
                            child: Text(
                              _birthDate == null
                                  ? strings.text('chooseBirthDate')
                                  : MaterialLocalizations.of(context)
                                        .formatMediumDate(_birthDate!),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _gender,
                          maxLength: 20,
                          decoration: InputDecoration(
                            labelText: _optionalLabel(strings, 'gender'),
                          ),
                        ),
                        if (_profileType == 'Estudiante') ...[
                          const SizedBox(height: 20),
                          Text(
                            strings.text('studentInformation'),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _educationLevel,
                            maxLength: 50,
                            decoration: InputDecoration(
                              labelText: _optionalLabel(
                                strings,
                                'educationLevel',
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _occupation,
                            maxLength: 100,
                            decoration: InputDecoration(
                              labelText: _optionalLabel(strings, 'occupation'),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _interests,
                            maxLines: 3,
                            maxLength: 10000,
                            decoration: InputDecoration(
                              labelText: _optionalLabel(strings, 'interests'),
                            ),
                          ),
                        ],
                        if (_profileType == 'Instructor') ...[
                          const SizedBox(height: 20),
                          Text(
                            strings.text('instructorInformation'),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _specialty,
                            maxLength: 150,
                            decoration: InputDecoration(
                              labelText: _optionalLabel(strings, 'specialty'),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _biography,
                            maxLines: 3,
                            maxLength: 10000,
                            decoration: InputDecoration(
                              labelText: _optionalLabel(strings, 'biography'),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _curriculumUrl,
                            keyboardType: TextInputType.url,
                            maxLength: 10000,
                            decoration: InputDecoration(
                              labelText: _optionalLabel(
                                strings,
                                'curriculumUrl',
                              ),
                            ),
                            validator: _validateUrl,
                          ),
                        ],
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: context.watch<AuthProvider>().loading
                              ? null
                              : _submit,
                          child: Text(strings.text('register')),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  String? _required(String? value) => value == null || value.trim().isEmpty
      ? AppLocalizations.of(context).text('requiredField')
      : null;

  String _optionalLabel(AppLocalizations strings, String key) =>
      '${strings.text(key)} (${strings.text('optional')})';

  String? _validateUrl(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final uri = Uri.tryParse(value.trim());
    if (uri == null ||
        !uri.hasAuthority ||
        !{'http', 'https'}.contains(uri.scheme.toLowerCase())) {
      return AppLocalizations.of(context).text('invalidProfileUrl');
    }
    return null;
  }

  Future<void> _selectBirthDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 20, 1, 1),
      firstDate: DateTime(1900),
      lastDate: DateTime(now.year, now.month, now.day),
    );
    if (selected != null && mounted) {
      setState(() => _birthDate = selected);
    }
  }
}
