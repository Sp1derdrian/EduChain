import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/localization/locale_provider.dart';
import '../../domain/models/api_models.dart';
import '../../domain/repositories/education_repository.dart';
import '../providers/auth_provider.dart';
import '../providers/courses_provider.dart';
import '../widgets/async_state.dart';
import '../widgets/course_offer_card.dart';
import 'course_detail_screen.dart';
import 'create_course_screen.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  List<JsonMap> _countries = [];
  List<JsonMap> _languages = [];
  int? _countryId;
  int? _languageId;
  String? _level;
  String? _error;
  bool _catalogsLoading = true;
  String? _appliedLocaleCode;

  static const _levels = ['Básico', 'Intermedio', 'Avanzado'];

  @override
  void initState() {
    super.initState();
    _loadCatalogs();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final code = context.watch<LocaleProvider>().locale.languageCode;
    if (_appliedLocaleCode == code) return;
    _appliedLocaleCode = code;
    if (_languages.isEmpty && _countries.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadOffers();
    });
  }

  Future<void> _loadCatalogs() async {
    setState(() {
      _catalogsLoading = true;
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
        _catalogsLoading = false;
      });
      await _loadOffers();
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = readableError(error);
          _catalogsLoading = false;
        });
      }
    }
  }

  Future<void> _loadOffers() async {
    try {
      await context.read<CoursesProvider>().loadOffers(
        countryId: _countryId,
        languageId: _languageId,
        level: _level,
      );
      if (mounted) setState(() => _error = null);
    } catch (error) {
      if (mounted) setState(() => _error = readableError(error));
    }
  }

  Future<void> _createCourse() async {
    final strings = AppLocalizations.of(context);
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const CreateCourseScreen()),
    );
    if (!mounted || created != true) return;
    setState(() {
      _countryId = null;
      _languageId = null;
      _level = null;
    });
    await _loadOffers();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(strings.text('courseCreated'))));
  }

  Future<void> _editCourse(int courseId) async {
    final strings = AppLocalizations.of(context);
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CreateCourseScreen(courseId: courseId),
      ),
    );
    if (!mounted || updated != true) return;
    await _loadOffers();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(strings.text('courseUpdated'))));
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final courses = context.watch<CoursesProvider>();
    final isInstructor =
        context.watch<AuthProvider>().profile?.isInstructor ?? false;
    if (_catalogsLoading) return const LoadingView();
    if (_error != null && _countries.isEmpty) {
      return ErrorView(message: _error!, onRetry: _loadCatalogs);
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              _filter(
                label: strings.text('country'),
                value: _countryId,
                values: _countries,
                onChanged: (value) {
                  setState(() => _countryId = value);
                  _loadOffers();
                },
              ),
              _filter(
                label: strings.text('language'),
                value: _languageId,
                values: _languages,
                onChanged: (value) {
                  setState(() => _languageId = value);
                  _loadOffers();
                },
              ),
              SizedBox(
                width: 170,
                child: DropdownButtonFormField<String>(
                  value: _level,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: strings.text('level'),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: [
                    DropdownMenuItem<String>(
                      value: null,
                      child: Text(strings.text('all')),
                    ),
                    ..._levels.map(
                      (value) => DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() => _level = value);
                    _loadOffers();
                  },
                ),
              ),
              if (isInstructor)
                FilledButton.icon(
                  onPressed: _createCourse,
                  icon: const Icon(Icons.add),
                  label: Text(strings.text('createCourse')),
                ),
            ],
          ),
        ),
        if (_error != null)
          MaterialBanner(
            content: Text(_error!),
            actions: [
              TextButton(
                onPressed: _loadOffers,
                child: Text(strings.text('retry')),
              ),
            ],
          ),
        Expanded(
          child: courses.loading && courses.offers.isEmpty
              ? const LoadingView()
              : courses.offers.isEmpty
              ? Center(child: Text(strings.text('noData')))
              : RefreshIndicator(
                  onRefresh: _loadOffers,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    itemCount: courses.offers.length,
                    itemBuilder: (context, index) {
                      final offer = courses.offers[index];
                      return CourseOfferCard(
                        offer: offer,
                        onEdit: isInstructor
                            ? () => _editCourse(
                                  (offer.course['id'] as num).toInt(),
                                )
                            : null,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                CourseDetailScreen(offerId: offer.id),
                          ),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Widget _filter({
    required String label,
    required int? value,
    required List<JsonMap> values,
    required ValueChanged<int?> onChanged,
  }) {
    return SizedBox(
      width: 165,
      child: DropdownButtonFormField<int>(
        value: value,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),
        ),
        items: [
          DropdownMenuItem<int>(
            value: null,
            child: Text(AppLocalizations.of(context).text('all')),
          ),
          ...values.map((item) {
            final id = (item['id'] as num).toInt();
            return DropdownMenuItem<int>(
              value: id,
              child: Text(item['nombre'] as String? ?? ''),
            );
          }),
        ],
        onChanged: onChanged,
      ),
    );
  }
}
