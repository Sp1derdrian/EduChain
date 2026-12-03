import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/localization/locale_provider.dart';
import 'core/network/dio_client.dart';
import 'core/theme/theme_provider.dart';
import 'data/datasources/api_data_source.dart';
import 'data/repositories/education_repository_impl.dart';
import 'domain/repositories/education_repository.dart';
import 'presentation/providers/analytics_provider.dart';
import 'presentation/providers/auth_provider.dart';
import 'presentation/providers/courses_provider.dart';
import 'presentation/screens/educhain_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  late final AuthProvider authProvider;
  final dioClient = DioClient(
    onUnauthorized: () => authProvider.handleUnauthorized(),
  );
  final repository = EducationRepositoryImpl(ApiDataSource(dioClient.dio));
  authProvider = AuthProvider(repository: repository, dioClient: dioClient);
  final localeProvider = LocaleProvider(repository: repository);
  localeProvider.addListener(
    () => dioClient.setLanguageCode(localeProvider.locale.languageCode),
  );
  authProvider.addListener(
    () => localeProvider.syncFromUser(authProvider.user),
  );

  await authProvider.initialize();

  runApp(
    MultiProvider(
      providers: [
        Provider<EducationRepository>.value(value: repository),
        Provider<DioClient>.value(value: dioClient),
        ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ChangeNotifierProvider<LocaleProvider>.value(value: localeProvider),
        ChangeNotifierProvider<ThemeProvider>(
          create: (_) => ThemeProvider(),
        ),
        ChangeNotifierProvider<CoursesProvider>(
          create: (_) => CoursesProvider(repository),
        ),
        ChangeNotifierProvider<AnalyticsProvider>(
          create: (_) => AnalyticsProvider(repository),
        ),
      ],
      child: const EduChainApp(),
    ),
  );
  unawaited(localeProvider.initialize(user: authProvider.user));
}
