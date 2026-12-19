import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data.dart';
import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/icons.dart';
import '../../core/ids.dart';
import '../../core/permissions.dart';
import '../../core/session/session.dart';
import '../../core/theme.dart';
import '../../widgets/basics.dart';
import '../../widgets/page.dart';
import '../consult/consult_data.dart';
import 'schedule_data.dart';

const queueTopics = [Topic.queue, Topic.appointments];

class AppointmentTile extends StatelessWidget {
  const AppointmentTile(this.appointment, {this.showDay = false, super.key});

  final Appointment appointment;
  final bool showDay;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final a = appointment;
    final clock = l.clock(a.time);
    final split = clock.lastIndexOf(' ');
    return AppCard(
      onTap: () => showAppointment(context, a),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          SizedBox(
            width: 62,
            child: Column(
              children: [
                if (showDay)
                  Text(
                    l.dayShortIso(a.date),
                    textAlign: TextAlign.center,
                    style: context.text.labelSmall,
                  ),
                Text(
                  split < 0 ? clock : clock.substring(0, split),
                  style: context.text.titleMedium!.tab.tint(AppColors.navy),
                ),
                if (split >= 0)
                  Text(clock.substring(split + 1), style: context.text.labelMedium),
              ],
            ),
          ),
          Container(
            width: 1,
            height: 40,
            margin: const EdgeInsets.symmetric(horizontal: Gap.md),
            color: AppColors.border,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  a.patient.label(l),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.titleSmall,
                ),
                // Starts with the typed reason, so it is cut at that text's end.
                TypedText(
                  [?a.reason, a.doctor.label(l)].where((s) => s.isNotEmpty).join('  ·  '),
                  maxLines: 1,
                  style: context.text.bodySmall,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Pill(a.status.label(l), tone: a.status.tone),
                    if (a.isOnline) Pill(l('Booked online', 'حجز إلكتروني'), icon: AppIcons.globe),
                    if (a.allergies.isNotEmpty)
                      Pill(
                        l('Allergy', 'حساسية'),
                        tone: Tone.danger,
                        icon: AppIcons.warningCircle,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class QueueTile extends ConsumerWidget {
  const QueueTile(this.entry, {this.onMoveUp, this.onMoveDown, super.key});

  final QueueEntry entry;

  /// Given when this entry can move, so the arrows know when to disable.
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final viewer = ref.watch(viewerProvider);
    final minutes = entry.minutesIn(cairoNow());
    final mine = viewer.isDoctor && entry.doctor.id == viewer.id;
    final active = entry.status == QueueStatus.waiting || entry.status == QueueStatus.withDoctor;
    final longWait = entry.status == QueueStatus.waiting && (minutes ?? 0) >= 30;
    return AppCard(
      borderColor: entry.urgent && active ? AppColors.warning : AppColors.border,
      padding: const EdgeInsets.all(14),
      onTap: entry.patient.id == null || !viewer.can(Permission.viewPatients)
          ? null
          : () => context.push('/patient/${entry.patient.id}'),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: entry.status == QueueStatus.withDoctor ? AppColors.navy : AppColors.navyTint,
                  borderRadius: const BorderRadius.all(Radii.md),
                ),
                child: Text(
                  '${entry.number}',
                  textScaler: TextScaler.noScaling,
                  style: context.text.titleMedium!.tab.tint(
                    entry.status == QueueStatus.withDoctor ? Colors.white : AppColors.navy,
                  ),
                ),
              ),
              const SizedBox(width: Gap.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.patient.label(l),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleSmall,
                    ),
                    Text(
                      [
                        if (!mine) entry.doctor.label(l),
                        ?entry.reason,
                        if (entry.appointmentTime != null) l.clock(entry.appointmentTime),
                      ].where((s) => s.isNotEmpty).join('  ·  '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodySmall!.tab,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Gap.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Pill(entry.status.label(l), tone: entry.status.tone),
                  if (minutes != null && active)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        l.minutes(minutes),
                        style: context.text.labelMedium!.tab
                            .tint(longWait ? AppColors.warning : AppColors.muted),
                      ),
                    ),
                ],
              ),
            ],
          ),
          if (entry.urgent && active)
            Padding(
              padding: const EdgeInsets.only(top: Gap.sm),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Pill(l('Urgent', 'عاجل'), tone: Tone.warning, icon: AppIcons.warningCircle),
              ),
            ),
          if (active && (mine || viewer.runsQueue)) ...[
            const SizedBox(height: Gap.md),
            _actions(context, ref, mine: mine, runsQueue: viewer.runsQueue),
          ],
        ],
      ),
    );
  }

  Widget _actions(BuildContext context, WidgetRef ref, {required bool mine, required bool runsQueue}) {
    final l = context.l;
    final api = ref.read(scheduleApiProvider);
    final waiting = entry.status == QueueStatus.waiting;
    return Row(
      children: [
        if (mine)
          Expanded(
            child: AppButton(
              waiting ? l('Start visit', 'ابدأ الكشف') : l('Continue visit', 'متابعة الكشف'),
              icon: AppIcons.stethoscope,
              small: true,
              onPressed: () => openVisit(context, ref, entry),
            ),
          )
        else if (waiting)
          Expanded(
            child: AppButton(
              l('Send to doctor', 'دخول للطبيب'),
              icon: AppIcons.door,
              kind: ButtonKind.secondary,
              small: true,
              onPressed: () => runAction(
                context,
                ref,
                () => api.setQueueStatus(entry.id, QueueStatus.withDoctor),
                changes: queueTopics,
              ),
            ),
          )
        else
          const Spacer(),
        if (runsQueue) ...[
          if (waiting) ...[
            const SizedBox(width: Gap.sm),
            RoundIconButton(
              icon: AppIcons.arrowUp,
              tooltip: l('Move up', 'تقديم'),
              onPressed: onMoveUp,
            ),
            const SizedBox(width: Gap.sm),
            RoundIconButton(
              icon: AppIcons.arrowDown,
              tooltip: l('Move down', 'تأخير'),
              onPressed: onMoveDown,
            ),
            const SizedBox(width: Gap.sm),
            RoundIconButton(
              icon: AppIcons.prohibit,
              tooltip: l('Did not come', 'لم يحضر'),
              onPressed: () async {
                final sure = await confirm(
                  context,
                  title: l('Remove from the queue?', 'إزالة من القائمة؟'),
                  message: l('${entry.patient.label(l)} will be marked as “did not come”.',
                      'سيتم تسجيل ${entry.patient.label(l)} كـ "لم يحضر".'),
                  action: l('Mark as absent', 'تسجيل غياب'),
                );
                if (sure && context.mounted) {
                  await runAction(
                    context,
                    ref,
                    () => api.setQueueStatus(entry.id, QueueStatus.noShow),
                    changes: queueTopics,
                  );
                }
              },
            ),
          ],
        ],
      ],
    );
  }
}

/// Today's queue as a column of tiles with working reorder arrows.
class QueueColumn extends ConsumerWidget {
  const QueueColumn(this.entries, {this.limit, super.key});

  final List<QueueEntry> entries;
  final int? limit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final api = ref.read(scheduleApiProvider);
    Future<void> move(QueueEntry entry, {required bool up}) => runAction(
          context,
          ref,
          () => api.moveInQueue(entry.id, up: up),
          changes: const [Topic.queue],
        );
    final shown = limit == null ? entries : entries.take(limit!).toList();
    return Column(
      children: [
        for (final (index, entry) in shown.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: Gap.md),
            child: QueueTile(
              entry,
              key: ValueKey(entry.id),
              onMoveUp: index == 0 ? null : () => move(entry, up: true),
              onMoveDown: index == entries.length - 1 ? null : () => move(entry, up: false),
            ),
          ),
      ],
    );
  }
}

/// Admits the patient, or returns to the visit already open for them.
Future<void> openVisit(BuildContext context, WidgetRef ref, QueueEntry entry) async {
  String? visitId;
  final started = await runAction(
    context,
    ref,
    () async => visitId = await ref.read(consultApiProvider).start(entry.id),
    changes: const [Topic.queue, Topic.appointments, Topic.visits],
  );
  if (!started || visitId == null || !context.mounted) return;
  await context.push('/visit/$visitId?patientId=${entry.patient.id}');
}

/// One booking with what can be done to it.
Future<void> showAppointment(BuildContext context, Appointment appointment) => showAppSheet(
      context,
      title: appointment.patient.label(context.l),
      subtitle:
          '${context.l.dayShortIso(appointment.date)}${context.l(', ', '، ')}${context.l.clock(appointment.time)}',
      builder: (_) => _AppointmentSheet(appointment),
    );

class _AppointmentSheet extends ConsumerStatefulWidget {
  const _AppointmentSheet(this.appointment);

  final Appointment appointment;

  @override
  ConsumerState<_AppointmentSheet> createState() => _AppointmentSheetState();
}

class _AppointmentSheetState extends ConsumerState<_AppointmentSheet> with Submitting {
  final _queueId = newId();

  Appointment get a => widget.appointment;

  Future<void> _do(Future<void> Function(ScheduleApi api) action, String done) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await submit(() => action(ref.read(scheduleApiProvider)), changes: queueTopics);
    if (!ok || !mounted) return;
    Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(content: Text(done)));
  }

  Future<void> _cancel() async {
    final l = context.l;
    final byPatient = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l('Cancel this booking?', 'إلغاء هذا الموعد؟')),
        content: Text(l(
          'Who asked to cancel? If it was the clinic, Synvera may message the patient on WhatsApp.',
          'من طلب الإلغاء؟ إذا كانت العيادة، قد يرسل سينفيرا رسالة واتساب للمريض.',
        )),
        actionsPadding: const EdgeInsets.fromLTRB(Gap.lg, 0, Gap.lg, Gap.lg),
        actions: [
          AppButton(
            l('The patient asked', 'المريض طلب الإلغاء'),
            kind: ButtonKind.secondary,
            small: true,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: Gap.sm),
          AppButton(
            l('The clinic is cancelling', 'العيادة تلغي الموعد'),
            kind: ButtonKind.danger,
            small: true,
            onPressed: () => Navigator.of(context).pop(false),
          ),
          const SizedBox(height: Gap.sm),
          AppButton(
            l('Keep the booking', 'الاحتفاظ بالموعد'),
            kind: ButtonKind.ghost,
            small: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
    if (byPatient == null) return;
    await _do((api) => api.cancel(a.id, byPatient: byPatient), l('Booking cancelled', 'تم إلغاء الموعد'));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final viewer = ref.watch(viewerProvider);
    final today = a.date == cairoToday();
    final canEdit = viewer.can(Permission.bookAppointments) && a.status.isOpen;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (a.allergies.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: Gap.md),
            child: Notice(
              '${l('Allergy', 'حساسية')}: ${a.allergies.join(l(', ', '، '))}',
              tone: Tone.danger,
            ),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Pill(a.status.label(l), tone: a.status.tone),
        ),
        const SizedBox(height: Gap.sm),
        DetailRow(l.doctor, a.doctor.label(l)),
        if (a.duration > 0) DetailRow(l('Length', 'المدة'), l.minutes(a.duration)),
        if (a.reason != null) DetailRow(l.reason, a.reason!, typed: true),
        if (a.patient.phone != null) DetailRow(l.phone, a.patient.phone!, ltr: true),
        const SizedBox(height: Gap.md),
        submitNotice,
        if (a.status == AppointmentStatus.pending && viewer.can(Permission.bookAppointments)) ...[
          AppButton(
            l('Confirm booking', 'تأكيد الحجز'),
            icon: AppIcons.check,
            busy: busy,
            onPressed: () => _do(
              (api) => api.review(a.id, accept: true),
              l('Booking confirmed', 'تم تأكيد الحجز'),
            ),
          ),
          const SizedBox(height: Gap.sm),
          AppButton(
            l('Decline', 'رفض الحجز'),
            kind: ButtonKind.secondary,
            onPressed: busy
                ? null
                : () => _do(
                      (api) => api.review(a.id, accept: false),
                      l('Booking declined', 'تم رفض الحجز'),
                    ),
          ),
          const SizedBox(height: Gap.sm),
        ],
        if (a.status == AppointmentStatus.scheduled && today && viewer.runsQueue) ...[
          AppButton(
            l('Check in', 'تسجيل الوصول'),
            icon: AppIcons.checkCircle,
            busy: busy,
            onPressed: () => _do(
              (api) => api.checkIn(_queueId, a.id),
              l('Added to the queue', 'تمت الإضافة إلى قائمة الانتظار'),
            ),
          ),
          const SizedBox(height: Gap.sm),
        ],
        Wrap(
          spacing: Gap.sm,
          runSpacing: Gap.sm,
          children: [
            if (a.patient.id != null && viewer.can(Permission.viewPatients))
              AppButton(
                l('Patient file', 'ملف المريض'),
                icon: AppIcons.identificationCard,
                kind: ButtonKind.secondary,
                small: true,
                expand: false,
                onPressed: () {
                  final router = GoRouter.of(context);
                  Navigator.of(context).pop();
                  router.push('/patient/${a.patient.id}');
                },
              ),
            if (canEdit && a.status == AppointmentStatus.scheduled)
              AppButton(
                l('Reschedule', 'تغيير الموعد'),
                icon: AppIcons.calendarBlank,
                kind: ButtonKind.secondary,
                small: true,
                expand: false,
                onPressed: () {
                  final router = GoRouter.of(context);
                  Navigator.of(context).pop();
                  router.push('/reschedule', extra: a);
                },
              ),
            if (canEdit && a.status == AppointmentStatus.scheduled && viewer.runsQueue &&
                a.date.compareTo(cairoToday()) <= 0)
              AppButton(
                l('Did not come', 'لم يحضر'),
                icon: AppIcons.prohibit,
                kind: ButtonKind.secondary,
                small: true,
                expand: false,
                onPressed: () => _do(
                  (api) => api.markNoShow(a.id),
                  l('Marked as absent', 'تم تسجيل الغياب'),
                ),
              ),
            if (canEdit && a.status == AppointmentStatus.scheduled)
              AppButton(
                l('Cancel booking', 'إلغاء الموعد'),
                icon: AppIcons.x,
                kind: ButtonKind.secondary,
                small: true,
                expand: false,
                onPressed: _cancel,
              ),
          ],
        ),
      ],
    );
  }
}

/// Online bookings need an answer, so they come before everything else.
class PendingBookingsNotice extends ConsumerWidget {
  const PendingBookingsNotice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    if (!ref.watch(viewerProvider).can(Permission.bookAppointments)) return const SizedBox.shrink();
    final total = ref.watch(pendingBookingsProvider).value?.total ?? 0;
    if (total == 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.md),
      child: Notice(
        total == 1
            ? l('One online booking needs an answer.', 'حجز إلكتروني واحد بانتظار ردك.')
            : l('$total online bookings need an answer.', '$total حجوزات إلكترونية بانتظار ردك.'),
        tone: Tone.warning,
        icon: AppIcons.calendarCheck,
        action: l('Review bookings', 'مراجعة الحجوزات'),
        onAction: () => context.push('/requests'),
      ),
    );
  }
}
