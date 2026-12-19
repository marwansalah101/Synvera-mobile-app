import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/data.dart';
import '../../core/json.dart';
import '../../core/session/session.dart';
import '../schedule/schedule_data.dart';

/// Today at the clinic. Reception gets queue counts and cash collected; owners
/// and doctors get their bookings, and owners also get revenue.
class Dashboard {
  Dashboard.from(Json json)
      : kpis = json.object('kpis') ?? const {},
        queue = [for (final row in json.rows('queue')) QueueEntry.from(row)],
        appointments = [for (final row in json.rows('appointments')) Appointment.from(row)],
        owed = [
          for (final row in json.object('outstandingBalances')?.rows('items') ?? const <Json>[])
            (
              id: row.text('id'),
              name: row.str('name'),
              nameAr: row.str('name_ar'),
              amount: row.number('amount'),
              detail: row.str('detail'),
            ),
        ],
        owedTotal = json.object('outstandingBalances')?.number('total') ?? 0,
        showsRevenue = json.object('meta')?.flag('canViewRevenue') ?? false;

  final Json kpis;
  final List<QueueEntry> queue;
  final List<Appointment> appointments;
  final List<({String id, String? name, String? nameAr, num amount, String? detail})> owed;
  final num owedTotal;
  final bool showsRevenue;

  /// Percent against yesterday. Null when yesterday had no revenue.
  int? get revenueChange => kpis.object('revenueTrend')?.integer('deltaPct');

  /// Bookings not yet arrived, in time order.
  List<Appointment> get upcoming =>
      [for (final a in appointments) if (a.status.isOpen) a]..sort((a, b) => a.time.compareTo(b.time));
}

final dashboardProvider = FutureProvider.autoDispose<Dashboard>((ref) async {
  ref.dependsOn([Topic.queue, Topic.appointments, Topic.billing]);
  final json = asJson(await ref.watch(apiProvider).get('/api/dashboard'));
  return Dashboard.from(json?.object('dashboard') ?? const {});
});
