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
import '../widgets/skeleton_card.dart';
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
  String _searchQuery = '';
  String? _error;
  bool _catalogsLoading = true;
  bool _recommendationsLoading = false;
  String? _appliedLocaleCode;
  List<EnrollmentRecord> _studentEnrollments = [];

  static const _levels = ['Básico', 'Intermedio', 'Avanzado'];

  @override
  void initState() {
    super.initState();
    _loadCatalogs();
    _recommendationsLoading =
        context.read<AuthProvider>().profile?.isStudent == true;
    _loadStudentEnrollments();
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

  Future<void> _loadStudentEnrollments() async {
    if (context.read<AuthProvider>().profile?.isStudent != true) return;
    final repository = context.read<EducationRepository>();
    try {
      final values = await repository.getMyCourses();
      if (!mounted) return;
      setState(() {
        _studentEnrollments = values
            .map((value) => EnrollmentRecord(raw: value))
            .toList();
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(readableError(error))));
    } finally {
      if (mounted) setState(() => _recommendationsLoading = false);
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
    final profile = context.watch<AuthProvider>().profile;
    final isInstructor = profile?.isInstructor ?? false;
    final isStudent = profile?.isStudent ?? false;
    if (_catalogsLoading) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: const [SkeletonCard(), SkeletonCard(), SkeletonCard()],
      );
    }
    if (_error != null && _countries.isEmpty) {
      return ErrorView(message: _error!, onRetry: _loadCatalogs);
    }
    final enrolledIds = <int>{
      ..._studentEnrollments.map((enrollment) => enrollment.offerId),
      ...courses.enrollments.map((enrollment) => enrollment.offerId),
    };
    final enrollments = [..._studentEnrollments, ...courses.enrollments];
    final recommendationIds = _recommendationsLoading
        ? <int>{}
        : _recommendations(courses.offers, enrolledIds, enrollments, isStudent);
    final visibleOffers =
        courses.offers.where((offer) {
          if (_searchQuery.trim().isEmpty) return true;
          final query = _searchQuery.trim().toLowerCase();
          return [
            offer.title,
            offer.description,
            offer.level,
            offer.institution,
          ].any((value) => value.toLowerCase().contains(query));
        }).toList()..sort((left, right) {
          final leftRecommended = recommendationIds.contains(left.id);
          final rightRecommended = recommendationIds.contains(right.id);
          if (leftRecommended == rightRecommended) return 0;
          return leftRecommended ? -1 : 1;
        });
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                decoration: InputDecoration(
                  labelText: strings.text('search'),
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  isDense: true,
                ),
                onChanged: (value) => setState(() => _searchQuery = value),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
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
                  if (isInstructor)
                    FilledButton.icon(
                      onPressed: _createCourse,
                      icon: const Icon(Icons.add),
                      label: Text(strings.text('createCourse')),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              _chipFacet(
                context,
                label: strings.text('level'),
                chips: [
                  _levelChip(strings, null),
                  for (final level in _levels) _levelChip(strings, level),
                ],
              ),
              _chipFacet(
                context,
                label: strings.text('language'),
                chips: [
                  ChoiceChip(
                    label: Text(strings.text('all')),
                    selected: _languageId == null,
                    onSelected: (_) {
                      setState(() => _languageId = null);
                      _loadOffers();
                    },
                  ),
                  for (final language in _languages)
                    ChoiceChip(
                      label: Text(language['nombre'] as String? ?? ''),
                      selected: _languageId == (language['id'] as num).toInt(),
                      onSelected: (_) {
                        final id = (language['id'] as num).toInt();
                        setState(
                          () => _languageId = _languageId == id ? null : id,
                        );
                        _loadOffers();
                      },
                    ),
                ],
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
              ? ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  children: const [
                    SkeletonCard(),
                    SkeletonCard(),
                    SkeletonCard(),
                  ],
                )
              : visibleOffers.isEmpty
              ? Center(child: Text(strings.text('noData')))
              : RefreshIndicator(
                  onRefresh: _loadOffers,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    itemCount: visibleOffers.length,
                    itemBuilder: (context, index) {
                      final offer = visibleOffers[index];
                      return CourseOfferCard(
                        offer: offer,
                        recommended: recommendationIds.contains(offer.id),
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

  Widget _chipFacet(
    BuildContext context, {
    required String label,
    required List<Widget> chips,
  }) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Row(
      children: [
        SizedBox(
          width: 78,
          child: Text(label, style: Theme.of(context).textTheme.labelLarge),
        ),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var index = 0; index < chips.length; index++) ...[
                  if (index > 0) const SizedBox(width: 6),
                  chips[index],
                ],
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _levelChip(AppLocalizations strings, String? level) {
    final key = switch (level) {
      'Básico' => 'levelBasic',
      'Intermedio' => 'levelIntermediate',
      'Avanzado' => 'levelAdvanced',
      _ => 'all',
    };
    return ChoiceChip(
      label: Text(strings.text(key)),
      selected: _level == level,
      onSelected: (_) {
        setState(() => _level = level);
        _loadOffers();
      },
    );
  }

  Set<int> _recommendations(
    List<CourseOffer> offers,
    Set<int> enrolledIds,
    List<EnrollmentRecord> enrollments,
    bool isStudent,
  ) {
    if (!isStudent) return {};
    final candidates = offers
        .where((offer) => !enrolledIds.contains(offer.id))
        .toList();
    if (candidates.isEmpty) return {};

    final currentRanks = enrollments
        .map((enrollment) => _levelRank(enrollment.course['nivel']))
        .where((rank) => rank > 0);
    final highestRank = currentRanks.isEmpty
        ? 0
        : currentRanks.reduce((left, right) => left > right ? left : right);
    final nextRanks = candidates
        .map((offer) => _levelRank(offer.level))
        .where((rank) => highestRank == 0 ? rank > 0 : rank > highestRank)
        .toList();
    final targetRank = nextRanks.isEmpty
        ? (highestRank == 3 ? 3 : 0)
        : nextRanks.reduce((left, right) => left < right ? left : right);
    if (targetRank == 0) return {};
    return candidates
        .where((offer) => _levelRank(offer.level) == targetRank)
        .map((offer) => offer.id)
        .toSet();
  }

  int _levelRank(dynamic level) {
    final normalized = '$level'.trim().toLowerCase();
    if ([
      'básico',
      'basico',
      'beginner',
      'débutant',
      'debutant',
    ].contains(normalized)) {
      return 1;
    }
    if ([
      'intermedio',
      'intermédiaire',
      'intermediaire',
      'intermediário',
      'intermediario',
      'intermediate',
    ].contains(normalized)) {
      return 2;
    }
    if ([
      'avanzado',
      'avancé',
      'avance',
      'avançado',
      'avancado',
      'advanced',
    ].contains(normalized)) {
      return 3;
    }
    return 0;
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
