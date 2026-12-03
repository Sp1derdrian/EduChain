import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_localizations.dart';
import '../../domain/models/api_models.dart';
import '../providers/analytics_provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/async_state.dart';
import '../widgets/edu_coach_panel.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  bool? _loadedForStudent;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isStudent = context.read<AuthProvider>().profile?.isStudent ?? true;
    if (_loadedForStudent != isStudent) {
      _loadedForStudent = isStudent;
      _load(isStudent);
    }
  }

  Future<void> _load(bool student) async {
    try {
      await context.read<AnalyticsProvider>().load(student: student);
    } catch (_) {
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final provider = context.watch<AnalyticsProvider>();
    final isStudent = context.watch<AuthProvider>().profile?.isStudent ?? true;
    if (provider.loading && provider.data.isEmpty) return const LoadingView();
    if (provider.error != null && provider.data.isEmpty) {
      return ErrorView(
        message: provider.error!,
        onRetry: () => _load(isStudent),
      );
    }
    return RefreshIndicator(
      onRefresh: () => _load(isStudent),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: isStudent
            ? _studentContent(context, strings, provider.data)
            : _adminContent(context, strings, provider.data),
      ),
    );
  }

  List<Widget> _studentContent(
    BuildContext context,
    AppLocalizations strings,
    JsonMap data,
  ) {
    final progress = asJsonList(data['progreso_por_curso']);
    final hours = (data['horas_completadas'] as num?)?.toDouble() ?? 0;
    final grade = (data['calificacion_promedio'] as num?)?.toDouble();
    final pending = (data['actividades_pendientes'] as num?)?.toInt() ?? 0;
    final coachSuggestions = <String>[
      if (pending > 0)
        strings.text('coachDashboardPending').replaceAll('{count}', '$pending'),
      if (grade != null)
        strings
            .text('coachDashboardGrade')
            .replaceAll('{grade}', grade.toStringAsFixed(1)),
      if (pending == 0 && grade == null) strings.text('coachDashboardStart'),
    ];
    return [
      Row(
        children: [
          Expanded(
            child: _metric(
              context,
              strings.text('hoursCompleted'),
              hours.toStringAsFixed(1),
              Icons.schedule,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _metric(
              context,
              strings.text('averageGrade'),
              grade?.toStringAsFixed(1) ?? '—',
              Icons.grade_outlined,
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      _metric(
        context,
        strings.text('pendingActivities'),
        '$pending',
        Icons.pending_actions,
      ),
      const SizedBox(height: 12),
      EduCoachPanel(suggestions: coachSuggestions),
      const SizedBox(height: 16),
      _chartCard(
        context,
        strings.text('progress'),
        progress.isEmpty
            ? Text(strings.text('noData'))
            : SizedBox(
                height: 260,
                child: BarChart(
                  BarChartData(
                    maxY: 100,
                    minY: 0,
                    barGroups: [
                      for (var index = 0; index < progress.length; index++)
                        BarChartGroupData(
                          x: index,
                          barRods: [
                            BarChartRodData(
                              toY:
                                  ((progress[index]['progreso_porcentaje']
                                              as num?) ??
                                          0)
                                      .toDouble(),
                              width: 22,
                              borderRadius: BorderRadius.circular(6),
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ],
                        ),
                    ],
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      leftTitles: const AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 34,
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            final index = value.toInt();
                            if (index < 0 || index >= progress.length) {
                              return const SizedBox.shrink();
                            }
                            final title =
                                progress[index]['curso'] as String? ?? '';
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                title.length > 10
                                    ? '${title.substring(0, 10)}…'
                                    : title,
                                style: const TextStyle(fontSize: 10),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    gridData: const FlGridData(show: true),
                    borderData: FlBorderData(show: false),
                  ),
                ),
              ),
      ),
    ];
  }

  List<Widget> _adminContent(
    BuildContext context,
    AppLocalizations strings,
    JsonMap data,
  ) {
    final income = asJsonList(data['ingresos_por_moneda_y_gateway']);
    final countries = asJsonList(data['inscripciones_por_pais']);
    final languages = asJsonList(data['inscripciones_por_idioma']);
    final completion = (data['tasa_finalizacion'] as num?)?.toDouble() ?? 0;
    final colorScheme = Theme.of(context).colorScheme;
    final highestRevenue = income.fold<double>(1, (highest, row) {
      final amount = double.tryParse('${row['ingresos']}') ?? 0;
      return amount > highest ? amount : highest;
    });
    return [
      _metric(
        context,
        strings.text('completionRate'),
        '${completion.toStringAsFixed(1)}%',
        Icons.task_alt,
      ),
      const SizedBox(height: 12),
      _chartCard(
        context,
        strings.text('revenue'),
        income.isEmpty
            ? Text(strings.text('noData'))
            : SizedBox(
                height: 270,
                child: BarChart(
                  BarChartData(
                    maxY: highestRevenue * 1.15,
                    barGroups: [
                      for (var index = 0; index < income.length; index++)
                        BarChartGroupData(
                          x: index,
                          barRods: [
                            BarChartRodData(
                              toY:
                                  double.tryParse(
                                    '${income[index]['ingresos']}',
                                  ) ??
                                  0,
                              width: 20,
                              borderRadius: BorderRadius.circular(5),
                              color: colorScheme.secondary,
                            ),
                          ],
                        ),
                    ],
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            final index = value.toInt();
                            if (index < 0 || index >= income.length) {
                              return const SizedBox.shrink();
                            }
                            final row = income[index];
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                '${row['gateway'] ?? ''}\n${row['moneda'] ?? ''}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 9),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    gridData: const FlGridData(show: true),
                    borderData: FlBorderData(show: false),
                  ),
                ),
              ),
      ),
      const SizedBox(height: 12),
      _pieCard(context, strings.text('enrollmentsByCountry'), countries),
      const SizedBox(height: 12),
      _pieCard(context, strings.text('enrollmentsByLanguage'), languages),
      const SizedBox(height: 12),
      _chartCard(
        context,
        strings.text('completionRate'),
        SizedBox(
          height: 180,
          child: PieChart(
            PieChartData(
              centerSpaceRadius: 42,
              sections: [
                PieChartSectionData(
                  value: completion.clamp(0, 100).toDouble(),
                  color: colorScheme.secondary,
                  title: '${completion.toStringAsFixed(0)}%',
                ),
                PieChartSectionData(
                  value: (100 - completion).clamp(0, 100).toDouble(),
                  color: colorScheme.surfaceContainerHighest,
                  title: '',
                ),
              ],
            ),
          ),
        ),
      ),
      _metric(
        context,
        strings.text('certificateVerifications'),
        '${asJsonMap(data['verificaciones_certificados'])['verificaciones'] ?? 0}',
        Icons.verified_user_outlined,
      ),
    ];
  }

  Widget _pieCard(BuildContext context, String title, List<JsonMap> entries) {
    final total = entries.fold<double>(
      0,
      (sum, entry) => sum + ((entry['inscripciones'] as num?)?.toDouble() ?? 0),
    );
    return _chartCard(
      context,
      title,
      entries.isEmpty
          ? Text(AppLocalizations.of(context).text('noData'))
          : SizedBox(
              height: 270,
              child: Row(
                children: [
                  Expanded(
                    child: PieChart(
                      PieChartData(
                        sections: [
                          for (var index = 0; index < entries.length; index++)
                            PieChartSectionData(
                              value:
                                  ((entries[index]['inscripciones'] as num?) ??
                                          0)
                                      .toDouble(),
                              title: '',
                              color: Colors
                                  .primaries[index % Colors.primaries.length],
                              radius: 78,
                            ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (var index = 0; index < entries.length; index++)
                          ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              radius: 6,
                              backgroundColor: Colors
                                  .primaries[index % Colors.primaries.length],
                            ),
                            title: Text(
                              '${entries[index]['pais'] ?? entries[index]['idioma'] ?? ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: Text(
                              total == 0
                                  ? '0'
                                  : '${(((entries[index]['inscripciones'] as num?)?.toDouble() ?? 0) * 100 / total).toStringAsFixed(0)}%',
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _metric(
    BuildContext context,
    String title,
    String value,
    IconData icon,
  ) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            child: Icon(icon),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title),
                const SizedBox(height: 4),
                Text(value, style: Theme.of(context).textTheme.headlineSmall),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _chartCard(BuildContext context, String title, Widget child) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          child,
        ],
      ),
    ),
  );
}
