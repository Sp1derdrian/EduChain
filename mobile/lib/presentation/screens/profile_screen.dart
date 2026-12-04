import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_localizations.dart';
import '../../domain/models/api_models.dart';
import '../../domain/repositories/education_repository.dart';
import '../providers/auth_provider.dart';
import '../widgets/async_state.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _surname = TextEditingController();
  final _email = TextEditingController();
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
  bool _loadingCatalogs = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user ?? <String, dynamic>{};
    final student = asJsonMap(user['estudiante']);
    final instructor = asJsonMap(user['instructor']);
    _name.text = user['nombre'] as String? ?? '';
    _surname.text = user['apellido'] as String? ?? '';
    _email.text = user['email'] as String? ?? '';
    _phone.text = user['telefono'] as String? ?? '';
    _gender.text = user['genero'] as String? ?? '';
    _educationLevel.text = student['nivel_educativo'] as String? ?? '';
    _occupation.text = student['ocupacion'] as String? ?? '';
    _interests.text = student['intereses'] as String? ?? '';
    _specialty.text = instructor['especialidad'] as String? ?? '';
    _biography.text = instructor['biografia'] as String? ?? '';
    _curriculumUrl.text = instructor['curriculum_url'] as String? ?? '';
    _countryId = (user['pais_residencia_id'] as num?)?.toInt();
    _languageId = (user['idioma_preferido_id'] as num?)?.toInt();
    final birthDate = DateTime.tryParse(
      user['fecha_nacimiento'] as String? ?? '',
    );
    if (birthDate != null) {
      _birthDate = DateTime(birthDate.year, birthDate.month, birthDate.day);
    }
    _loadCatalogs();
  }

  @override
  void dispose() {
    _name.dispose();
    _surname.dispose();
    _email.dispose();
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
      _loadingCatalogs = true;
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
        if (!_countries.any((item) => _itemId(item) == _countryId)) {
          _countryId = _countries.isEmpty ? null : _itemId(_countries.first);
        }
        if (!_languages.any((item) => _itemId(item) == _languageId)) {
          _languageId = _languages.isEmpty ? null : _itemId(_languages.first);
        }
      });
    } catch (error) {
      if (mounted) setState(() => _error = readableError(error));
    } finally {
      if (mounted) setState(() => _loadingCatalogs = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_countryId == null || _languageId == null) {
      setState(
        () =>
            _error = AppLocalizations.of(context).text('chooseCountryLanguage'),
      );
      return;
    }
    final profile = context.read<AuthProvider>().profile;
    final values = <String, dynamic>{
      'nombre': _name.text.trim(),
      'apellido': _surname.text.trim(),
      'pais_residencia_id': _countryId,
      'idioma_preferido_id': _languageId,
      'telefono': _phone.text.trim(),
      'fecha_nacimiento': _birthDate == null
          ? null
          : _birthDate!.toIso8601String().split('T').first,
      'genero': _gender.text.trim(),
      if (profile?.isStudent ?? false) ...{
        'nivel_educativo': _educationLevel.text.trim(),
        'ocupacion': _occupation.text.trim(),
        'intereses': _interests.text.trim(),
      },
      if (profile?.isInstructor ?? false) ...{
        'especialidad': _specialty.text.trim(),
        'biografia': _biography.text.trim(),
        'curriculum_url': _curriculumUrl.text.trim(),
      },
    };
    try {
      await context.read<AuthProvider>().updateProfile(values);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).text('profileSaved')),
        ),
      );
    } catch (error) {
      if (mounted) setState(() => _error = readableError(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile;
    return Scaffold(
      appBar: AppBar(title: Text(strings.text('userProfile'))),
      body: _loadingCatalogs
          ? const LoadingView()
          : _error != null && (_countries.isEmpty || _languages.isEmpty)
          ? ErrorView(message: _error!, onRetry: _loadCatalogs)
          : Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _sectionTitle(
                          strings.text('personalInformation'),
                          context,
                        ),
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
                          readOnly: true,
                          decoration: InputDecoration(
                            labelText: strings.text('email'),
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
                                  value: _itemId(item),
                                  child: Text(item['nombre'] as String),
                                ),
                              )
                              .toList(),
                          onChanged: (value) =>
                              setState(() => _countryId = value),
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
                        _birthDateField(strings),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _gender,
                          maxLength: 20,
                          decoration: InputDecoration(
                            labelText: _optionalLabel(strings, 'gender'),
                          ),
                        ),
                        const SizedBox(height: 20),
                        _sectionTitle(
                          strings.text('accountPreferences'),
                          context,
                        ),
                        DropdownButtonFormField<int>(
                          value: _languageId,
                          decoration: InputDecoration(
                            labelText: strings.text('language'),
                          ),
                          items: _languages
                              .map(
                                (item) => DropdownMenuItem(
                                  value: _itemId(item),
                                  child: Text(item['nombre'] as String),
                                ),
                              )
                              .toList(),
                          onChanged: (value) =>
                              setState(() => _languageId = value),
                        ),
                        if (profile?.isStudent ?? false) ...[
                          const SizedBox(height: 20),
                          _sectionTitle(
                            strings.text('studentInformation'),
                            context,
                          ),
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
                        if (profile?.isInstructor ?? false) ...[
                          const SizedBox(height: 20),
                          _sectionTitle(
                            strings.text('instructorInformation'),
                            context,
                          ),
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
                          onPressed: auth.loading ? null : _save,
                          child: Text(strings.text('saveChanges')),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _birthDateField(AppLocalizations strings) => Row(
    children: [
      Expanded(
        child: InkWell(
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
      ),
      if (_birthDate != null)
        IconButton(
          tooltip: strings.text('cancel'),
          onPressed: () => setState(() => _birthDate = null),
          icon: const Icon(Icons.clear),
        ),
    ],
  );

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

  Widget _sectionTitle(String title, BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(title, style: Theme.of(context).textTheme.titleMedium),
  );

  int _itemId(JsonMap item) => (item['id'] as num).toInt();

  String _optionalLabel(AppLocalizations strings, String key) =>
      '${strings.text(key)} (${strings.text('optional')})';

  String? _required(String? value) => value == null || value.trim().isEmpty
      ? AppLocalizations.of(context).text('requiredField')
      : null;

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
}
