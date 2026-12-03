import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/localization/locale_provider.dart';
import '../providers/courses_provider.dart';
import '../widgets/async_state.dart';
import '../widgets/skeleton_card.dart';
import 'course_progress_screen.dart';

class MyCoursesScreen extends StatefulWidget {
  const MyCoursesScreen({super.key});

  @override
  State<MyCoursesScreen> createState() => _MyCoursesScreenState();
}

class _MyCoursesScreenState extends State<MyCoursesScreen> {
  String? _error;
  String? _appliedLocaleCode;

  @override
  void initState() {
    super.initState();
    _appliedLocaleCode = context.read<LocaleProvider>().locale.languageCode;
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final code = context.watch<LocaleProvider>().locale.languageCode;
    if (_appliedLocaleCode == code) return;
    _appliedLocaleCode = code;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() async {
    try {
      await context.read<CoursesProvider>().loadMyCourses();
      if (mounted) setState(() => _error = null);
    } catch (error) {
      if (mounted) setState(() => _error = readableError(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final provider = context.watch<CoursesProvider>();
    if (_error != null && provider.enrollments.isEmpty) {
      return ErrorView(message: _error!, onRetry: _load);
    }
    if (provider.loading && provider.enrollments.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          SkeletonCard(showProgress: true),
          SkeletonCard(showProgress: true),
          SkeletonCard(showProgress: true),
        ],
      );
    }
    if (provider.enrollments.isEmpty) {
      return Center(child: Text(strings.text('noData')));
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: provider.enrollments.length,
        itemBuilder: (context, index) {
          final enrollment = provider.enrollments[index];
          return Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: CircleAvatar(child: Text('${enrollment.progress}%')),
              title: Text(enrollment.title),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: enrollment.progress / 100,
                        minHeight: 8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${strings.text('progress')}: ${enrollment.progress}% · ${enrollment.state}',
                    ),
                  ],
                ),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      CourseProgressScreen(enrollment: enrollment.raw),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
