import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/session/session.dart';

/// The ranges the screen offers, each with the bucket that suits it.
enum Period {
  week(7, 'day'),
  month(30, 'day'),
  quarter(90, 'week'),
  year(365, 'month');

  const Period(this.days, this.granularity);

  final int days;
  final String granularity;

  /// The first day of the range, counted back from [today].
  DateTime from(DateTime today) => this == year
      ? DateTime.utc(today.year, today.month - 11)
      : today.subtract(Duration(days: days - 1));
}

typedef AnalyticsQuery = ({Period period, String? doctorId});

typedef Bucket = ({DateTime? date, num value});

class Analytics {
  Analytics.from(Json json)
      : kpis = json.object('kpis') ?? const {},
        revenue = [
          for (final row in json.object('revenueTrend')?.rows('points') ?? const <Json>[])
            (date: parseDay(row.str('date')), value: row.number('revenue')),
        ],
        visits = [
          for (final row in json.object('appointmentsTrend')?.rows('points') ?? const <Json>[])
            (date: parseDay(row.str('date')), value: row.number('count')),
        ],
        byWeekday = {
          for (final row in json.object('appointmentsTrend')?.rows('byWeekday') ?? const <Json>[])
            row.text('day'): row.number('count'),
        },
        done = json.object('appointmentsTrend')?.number('doneCount') ?? 0,
        noShows = json.object('appointmentsTrend')?.number('noShowCount') ?? 0,
        cancelled = json.object('appointmentsTrend')?.number('cancelledCount') ?? 0,
        doctors = json.rows('doctorComparison'),
        diagnoses = json.rows('diagnosisMix'),
        returning = json.object('patientMix')?.number('returning') ?? 0,
        newPatients = json.object('patientMix')?.number('newPatients') ?? 0,
        finance = json.object('financialSummary'),
        procedures = json.rows('topProcedures'),
        comparesDoctors = json.object('meta')?.flag('canCompareDoctors') ?? false,
        seesRevenue = json.object('meta')?.flag('canViewRevenue') ?? false;

  final Json kpis;
  final List<Bucket> revenue;
  final List<Bucket> visits;
  final Map<String, num> byWeekday;
  final num done;
  final num noShows;
  final num cancelled;
  final List<Json> doctors;
  final List<Json> diagnoses;
  final num returning;
  final num newPatients;
  final Json? finance;
  final List<Json> procedures;
  final bool comparesDoctors;
  final bool seesRevenue;

  Map<String, num> get expensesByCategory => {
        for (final entry in (finance?.object('expensesByCategory') ?? const {}).entries)
          if (entry.value is num) entry.key: entry.value as num,
      };
}

final analyticsProvider =
    FutureProvider.autoDispose.family<Analytics, AnalyticsQuery>((ref, query) async {
  ref.dependsOn([Topic.billing, Topic.visits, Topic.appointments]);
  final today = dateOnly(cairoNow());
  final json = asJson(await ref.watch(apiProvider).get('/api/analytics', query: {
    'dateFrom': isoDay(query.period.from(today)),
    'dateTo': isoDay(today),
    'granularity': query.period.granularity,
    'doctorId': query.doctorId,
  }));
  return Analytics.from(json?.object('analytics') ?? const {});
});
