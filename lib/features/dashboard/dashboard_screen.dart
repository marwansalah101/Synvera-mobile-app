import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data.dart';
import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/icons.dart';
import '../../core/json.dart';
import '../../core/permissions.dart';
import '../../core/session/session.dart';
import '../../core/session/viewer.dart';
import '../../core/theme.dart';
import '../../widgets/basics.dart';
import '../../widgets/page.dart';
import '../../widgets/states.dart';
import '../notifications/notifications_data.dart';
import '../schedule/pickers.dart';
import '../schedule/schedule_widgets.dart';
import 'dashboard_data.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final viewer = ref.watch(viewerProvider);
    final name = l.name(viewer.name, viewer.nameAr);
    final unread = ref.watch(notificationsProvider).value?.unread ?? 0;
    return AutoRefresh(
      topics: const [Topic.queue, Topic.appointments, Topic.notifications],
      child: AppPage(
        title: name.isEmpty ? l('Today', 'اليوم') : name,
        // The date first: a long clinic name is cut, the date never is.
        subtitle: [
          '${l.weekday(cairoNow())} ${cairoNow().day} ${l.month(cairoNow())}',
          l.name(viewer.clinicName, viewer.clinicNameAr),
        ].where((s) => s.isNotEmpty).join('  ·  '),
        actions: [
          TopBarAction(
            icon: AppIcons.bell,
            tooltip: l('Notifications', 'الإشعارات'),
            badge: unread,
            onPressed: () => context.push('/notifications'),
          ),
        ],
        onRefresh: () => ref.refresh(dashboardProvider.future),
        children: [
          const PendingBookingsNotice(),
          AsyncView(
            value: ref.watch(dashboardProvider),
            onRetry: () => ref.invalidate(dashboardProvider),
            builder: (data) => _Content(data, viewer: viewer),
          ),
        ],
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content(this.data, {required this.viewer});

  final Dashboard data;
  final Viewer viewer;

  /// Reception's payload is the only one that counts finished visits.
  bool get _reception => data.kpis.containsKey('doneToday');

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (data.showsRevenue) ...[_Revenue(data), const SizedBox(height: Gap.md)],
        TileGrid(children: _reception ? _receptionTiles(l) : _clinicTiles(l)),
        _QuickActions(viewer),
        SectionHeader(
          l('Queue now', 'قائمة الانتظار الآن'),
          count: data.queue.length,
          action: data.queue.length > 4 ? l('See all', 'عرض الكل') : null,
          onAction: () => context.push('/queue'),
        ),
        if (data.queue.isEmpty)
          AppCard(
            child: EmptyState(
              compact: true,
              icon: AppIcons.hourglassMedium,
              title: l('No one is waiting', 'لا أحد في الانتظار'),
              message: l('Patients appear here once they are checked in.',
                  'يظهر المرضى هنا بعد تسجيل وصولهم.'),
            ),
          )
        else
          QueueColumn(data.queue, limit: 4),
        if (data.upcoming.isNotEmpty) ...[
          SectionHeader(
            l('Next bookings', 'المواعيد القادمة'),
            count: data.upcoming.length,
            action: l('Schedule', 'المواعيد'),
            onAction: () => context.go('/schedule'),
          ),
          for (final appointment in data.upcoming.take(4))
            Padding(
              padding: const EdgeInsets.only(bottom: Gap.md),
              child: AppointmentTile(appointment, key: ValueKey(appointment.id)),
            ),
        ],
        if (data.owed.isNotEmpty) ...[
          SectionHeader(l('Money owed', 'مبالغ مستحقة')),
          RowGroup(
            children: [
              for (final row in data.owed)
                LinkRow(
                  title: l.name(row.name, row.nameAr),
                  subtitle: row.detail,
                  trailing: Text(l.money(row.amount), style: context.text.titleSmall!.tab),
                  onTap: () => context.push('/patient/${row.id}'),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: 6),
                child: DetailRow(
                  l('All patients', 'إجمالي المرضى'),
                  l.money(data.owedTotal),
                  strong: true,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  List<Widget> _receptionTiles(L10n l) => [
        StatTile(
          label: l('Collected today', 'المحصّل اليوم'),
          value: l.money(data.kpis.number('collectedToday')),
          icon: AppIcons.coins,
          tone: Tone.success,
        ),
        StatTile(
          label: l('Bookings today', 'مواعيد اليوم'),
          value: '${data.kpis.integer('reservationsToday')}',
          icon: AppIcons.calendarBlank,
        ),
        StatTile(
          label: l('Waiting', 'في الانتظار'),
          value: '${data.kpis.integer('waitingNow')}',
          icon: AppIcons.hourglassMedium,
          tone: Tone.warning,
          note: l('${data.kpis.integer('withDoctorNow')} with a doctor',
              '${data.kpis.integer('withDoctorNow')} مع الطبيب'),
        ),
        StatTile(
          label: l('Visits done', 'كشوفات انتهت'),
          value: '${data.kpis.integer('doneToday')}',
          icon: AppIcons.checkCircle,
          note: l('of ${data.kpis.integer('checkedInToday')} checked in',
              'من ${data.kpis.integer('checkedInToday')} وصلوا'),
        ),
      ];

  List<Widget> _clinicTiles(L10n l) => [
        StatTile(
          label: l('Bookings today', 'مواعيد اليوم'),
          value: '${data.kpis.integer('reservationsToday')}',
          icon: AppIcons.calendarBlank,
        ),
        StatTile(
          label: l('In the clinic now', 'في العيادة الآن'),
          value: '${data.kpis.integer('waitingNow')}',
          icon: AppIcons.hourglassMedium,
          tone: Tone.warning,
        ),
      ];
}

class _Revenue extends StatelessWidget {
  const _Revenue(this.data);

  final Dashboard data;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final change = data.revenueChange;
    final unpaid = data.kpis.integer('unpaidCount');
    return AppCard(
      onTap: () => context.go('/billing'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l('Collected today', 'المحصّل اليوم'), style: context.text.labelMedium),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    l.money(data.kpis.number('revenue')),
                    style: context.text.displaySmall!.tab,
                  ),
                ),
              ),
              if (change != null && change != 0) ...[
                const SizedBox(width: Gap.sm),
                Pill(
                  '${change.abs()}%',
                  icon: change > 0 ? AppIcons.arrowUp : AppIcons.arrowDown,
                  tone: change > 0 ? Tone.success : Tone.warning,
                ),
              ],
            ],
          ),
          Text(
            [
              if (change != null)
                change == 0
                    ? l('Same as yesterday', 'مثل أمس')
                    : change > 0
                        ? l('More than yesterday', 'أكثر من أمس')
                        : l('Less than yesterday', 'أقل من أمس'),
              if (unpaid > 0)
                l('${l.money(data.kpis.number('unpaidAmount'))} unpaid on $unpaid invoices',
                    '${l.money(data.kpis.number('unpaidAmount'))} غير مدفوع على $unpaid فاتورة')
              else
                l('Every invoice today is paid', 'كل فواتير اليوم مدفوعة'),
            ].join('  ·  '),
            style: context.text.bodySmall!.tab,
          ),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions(this.viewer);

  final Viewer viewer;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final actions = [
      if (viewer.can(Permission.bookAppointments))
        (AppIcons.calendarPlus, l('Book', 'حجز'), '/book'),
      if (viewer.runsQueue) (AppIcons.personSimpleWalk, l('Walk-in', 'بدون موعد'), '/walk-in'),
      if (canAddPatients(viewer.permissions))
        (AppIcons.userPlus, l('New patient', 'مريض جديد'), '/patients/new'),
      if (viewer.can(Permission.logPayments))
        (AppIcons.receipt, l('New invoice', 'فاتورة جديدة'), '/invoices/new'),
      if (viewer.isDoctor && viewer.can(Permission.sendPrescriptions))
        (AppIcons.pill, l('Prescribe', 'روشتة'), '/prescriptions/new'),
    ];
    if (actions.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: Gap.md),
      child: Row(
        children: [
          for (final (index, (icon, label, path)) in actions.take(4).indexed) ...[
            if (index > 0) const SizedBox(width: Gap.sm),
            Expanded(
              child: AppCard(
                padding: const EdgeInsets.symmetric(vertical: Gap.md, horizontal: 4),
                onTap: () => context.push(path),
                child: Column(
                  children: [
                    Icon(icon, color: AppColors.navy, size: 22),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        style: context.text.labelMedium!.semibold.tint(AppColors.title),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
