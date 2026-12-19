import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/icons.dart';
import '../../core/json.dart';
import '../../core/session/session.dart';
import '../../core/theme.dart';
import '../../widgets/basics.dart';
import '../../widgets/charts.dart';
import '../../widgets/fields.dart';
import '../../widgets/page.dart';
import '../../widgets/states.dart';
import '../billing/billing_data.dart';
import '../schedule/schedule_data.dart';
import 'analytics_data.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  Period _period = Period.month;
  String? _doctorId;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final viewer = ref.watch(viewerProvider);
    final query = (period: _period, doctorId: _doctorId);
    final value = ref.watch(analyticsProvider(query));
    final doctors = viewer.isAdmin ? ref.watch(doctorsProvider).value ?? const <Doctor>[] : const [];
    return AppPage(
      title: l('Analytics', 'التحليلات'),
      onRefresh: () => ref.refresh(analyticsProvider(query).future),
      children: [
        FilterBar<Period>(
          options: {
            Period.week: l('7 days', '7 أيام'),
            Period.month: l('30 days', '30 يومًا'),
            Period.quarter: l('90 days', '90 يومًا'),
            Period.year: l('12 months', '12 شهرًا'),
          },
          value: _period,
          onChanged: (period) => setState(() => _period = period),
        ),
        if (doctors.length > 1) ...[
          const SizedBox(height: Gap.sm),
          FilterBar<String?>(
            options: {
              null: l('All doctors', 'كل الأطباء'),
              for (final doctor in doctors) doctor.id: doctor.label(l),
            },
            value: _doctorId,
            onChanged: (id) => setState(() => _doctorId = id),
          ),
        ],
        const SizedBox(height: Gap.lg),
        AsyncView(
          value: value,
          onRetry: () => ref.invalidate(analyticsProvider(query)),
          loading: const LoadingRows(count: 4, height: 110),
          builder: (data) => AnimatedOpacity(
            // A new range keeps the old numbers on screen, faded, until it loads.
            opacity: value.isLoading ? 0.5 : 1,
            duration: const Duration(milliseconds: 150),
            child: _Report(data, period: _period),
          ),
        ),
      ],
    );
  }
}

class _Report extends StatelessWidget {
  const _Report(this.data, {required this.period});

  final Analytics data;
  final Period period;

  String _bucket(L10n l, DateTime? date) {
    if (date == null) return '';
    return period == Period.year ? l.month(date) : l.bucketDay(date);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final k = data.kpis;
    String count(num value) => formatNumber(value);
    String percent(num value) => '${formatNumber(value, maxDecimals: 1)}%';
    final outcomes = data.done + data.noShows + data.cancelled;
    final patients = data.returning + data.newPatients;
    final expenses = data.expensesByCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    const weekdays = ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
    final weekdayDates = {
      for (final (index, day) in weekdays.indexed) day: DateTime.utc(2026, 1, 3 + index),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TileGrid(
          children: [
            if (data.seesRevenue)
              StatTile(
                label: l('Collected', 'المحصّل'),
                value: l.money(k.number('totalRevenue')),
                icon: AppIcons.handCoins,
                tone: Tone.success,
                note: l('${l.money(k.number('avgRevenuePerDay'))} a day',
                    '${l.money(k.number('avgRevenuePerDay'))} يوميًا'),
              ),
            StatTile(
              label: l('Appointments', 'المواعيد'),
              value: count(k.number('totalAppointments')),
              icon: AppIcons.calendarCheck,
            ),
            StatTile(
              label: l('Patients seen', 'المرضى'),
              value: count(k.number('totalPatients')),
              icon: AppIcons.users,
              note: l('${percent(k.number('returningPct'))} came back',
                  '${percent(k.number('returningPct'))} عادوا'),
            ),
            StatTile(
              label: l('Did not come', 'لم يحضروا'),
              value: percent(k.number('noShowRate')),
              icon: AppIcons.calendarX,
              tone: Tone.warning,
            ),
          ],
        ),
        if (data.seesRevenue && data.revenue.isNotEmpty) ...[
          const SizedBox(height: Gap.lg),
          ChartCard(
            title: l('Money collected', 'المبالغ المحصلة'),
            subtitle: l('Payments, after refunds', 'المدفوعات بعد خصم المسترد'),
            points: [for (final b in data.revenue) (label: _bucket(l, b.date), value: b.value)],
            format: l.money,
            summary: l('Money collected over the period', 'المبالغ المحصلة خلال الفترة'),
          ),
        ],
        if (data.visits.isNotEmpty) ...[
          const SizedBox(height: Gap.lg),
          ChartCard(
            title: l('Appointments', 'المواعيد'),
            points: [for (final b in data.visits) (label: _bucket(l, b.date), value: b.value)],
            format: count,
            summary: l('Appointments over the period', 'المواعيد خلال الفترة'),
          ),
        ],
        if (data.byWeekday.isNotEmpty) ...[
          const SizedBox(height: Gap.lg),
          ChartCard(
            title: l('Busiest days', 'أكثر الأيام ازدحامًا'),
            points: [
              for (final day in weekdays)
                (label: l.weekday(weekdayDates[day]!), value: data.byWeekday[day] ?? 0),
            ],
            format: count,
            summary: l('Appointments by day of the week', 'المواعيد حسب أيام الأسبوع'),
          ),
        ],
        if (outcomes > 0)
          _Section(
            title: l('How appointments ended', 'نتيجة المواعيد'),
            child: BarList(
              max: outcomes,
              format: count,
              rows: [
                (label: l('Seen', 'تم الكشف'), value: data.done),
                (label: l('Did not come', 'لم يحضر'), value: data.noShows),
                (label: l('Cancelled', 'ملغي'), value: data.cancelled),
              ],
            ),
          ),
        if (patients > 0)
          _Section(
            title: l('New and returning patients', 'مرضى جدد وعائدون'),
            child: BarList(
              max: patients,
              format: count,
              rows: [
                (label: l('Returning', 'عائدون'), value: data.returning),
                (label: l('New', 'جدد'), value: data.newPatients),
              ],
            ),
          ),
        if (data.doctors.length > 1)
          _Section(
            title: data.seesRevenue
                ? l('Collected by doctor', 'المحصّل حسب الطبيب')
                : l('Patients by doctor', 'المرضى حسب الطبيب'),
            child: BarList(
              format: data.seesRevenue ? l.money : count,
              rows: _ranked([
                for (final row in data.doctors)
                  (
                    label: l.name(row.str('name'), row.str('nameAr')),
                    value: data.seesRevenue ? row.number('revenue') : row.number('patients'),
                  ),
              ]),
            ),
          ),
        if (data.diagnoses.isNotEmpty)
          _Section(
            title: l('Most common diagnoses', 'أكثر التشخيصات'),
            child: BarList(
              format: count,
              rows: _ranked([
                for (final row in data.diagnoses)
                  (label: row.text('name'), value: row.number('count')),
              ]).take(6).toList(),
            ),
          ),
        if (data.seesRevenue && data.procedures.isNotEmpty)
          _Section(
            title: l('Top procedures', 'أكثر الإجراءات دخلًا'),
            child: BarList(
              format: l.money,
              rows: _ranked([
                for (final row in data.procedures)
                  (label: row.text('name'), value: row.number('revenue')),
              ]).take(6).toList(),
            ),
          ),
        if (data.seesRevenue && data.finance != null) ...[
          _Section(
            title: l('Money in and out', 'الإيرادات والمصروفات'),
            child: Column(
              children: [
                DetailRow(l('Collected', 'المحصّل'), l.money(data.finance!.number('revenue'))),
                DetailRow(l('Expenses', 'المصروفات'), l.money(data.finance!.number('totalExpenses'))),
                const Divider(),
                DetailRow(
                  l('Left after expenses', 'الصافي'),
                  l.money(data.finance!.number('netProfit')),
                  strong: true,
                ),
                if (expenses.isNotEmpty) ...[
                  const SizedBox(height: Gap.lg),
                  BarList(
                    format: l.money,
                    rows: [
                      for (final entry in expenses)
                        (label: expenseCategoryLabel(l, entry.key), value: entry.value),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  static List<ChartPoint> _ranked(List<ChartPoint> rows) =>
      rows..sort((a, b) => b.value.compareTo(a.value));
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: Gap.lg),
        child: AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: context.text.titleMedium!.tint(AppColors.title)),
              const SizedBox(height: Gap.md),
              child,
            ],
          ),
        ),
      );
}
