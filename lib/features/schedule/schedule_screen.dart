import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data.dart';
import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/icons.dart';
import '../../core/permissions.dart';
import '../../core/session/session.dart';
import '../../core/theme.dart';
import '../../widgets/basics.dart';
import '../../widgets/fields.dart';
import '../../widgets/page.dart';
import '../../widgets/states.dart';
import 'schedule_data.dart';
import 'schedule_widgets.dart';

class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({super.key});

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen> {
  DateTime _day = dateOnly(cairoNow());
  String? _doctorId;

  Future<void> _chooseDay() async {
    final picked = await pickDay(context, initial: _day);
    if (picked != null) setState(() => _day = picked);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final viewer = ref.watch(viewerProvider);
    final api = ref.watch(scheduleApiProvider);
    final ownOnly = viewer.isDoctor && !viewer.isAdmin;
    final doctorId = ownOnly ? viewer.id : _doctorId;
    final doctors = ownOnly ? const <Doctor>[] : ref.watch(doctorsProvider).value ?? const [];
    final day = isoDay(_day);

    return AutoRefresh(
      topics: const [Topic.appointments],
      child: Scaffold(
        appBar: AppTopBar(
          title: l('Schedule', 'المواعيد'),
          actions: [
            if (viewer.runsQueue)
              TopBarAction(
                icon: AppIcons.personSimpleWalk,
                tooltip: l('Walk-in', 'مريض بدون موعد'),
                onPressed: () => context.push('/walk-in'),
              ),
            TopBarAction(
              icon: AppIcons.calendarBlank,
              tooltip: l('Choose a day', 'اختر يومًا'),
              onPressed: _chooseDay,
            ),
          ],
        ),
        floatingActionButton: viewer.can(Permission.bookAppointments)
            ? AddButton(l('Book', 'حجز'), onPressed: () => context.push('/book?date=$day'))
            : null,
        body: PagedList<Appointment>(
          queryKey: (day, doctorId),
          topics: const [Topic.appointments],
          bottomPadding: 96,
          load: (page) =>
              api.appointments(dateFrom: day, dateTo: day, doctorId: doctorId, page: page),
          header: [
            const PendingBookingsNotice(),
            DayStrip(value: _day, onChanged: (day) => setState(() => _day = day)),
            if (doctors.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: Gap.md),
                child: FilterBar<String?>(
                  options: {
                    null: l('All doctors', 'كل الأطباء'),
                    for (final doctor in doctors) doctor.id: doctor.label(l),
                  },
                  value: _doctorId,
                  onChanged: (id) => setState(() => _doctorId = id),
                ),
              ),
            const SizedBox(height: Gap.lg),
          ],
          empty: EmptyState(
            icon: AppIcons.calendarBlank,
            title: l('No bookings on this day', 'لا توجد مواعيد في هذا اليوم'),
            message: l('New bookings for this day appear here.', 'تظهر هنا مواعيد هذا اليوم عند حجزها.'),
          ),
          itemBuilder: (context, appointment) =>
              AppointmentTile(appointment, key: ValueKey(appointment.id)),
        ),
      ),
    );
  }
}

/// Online bookings waiting for the clinic to confirm or decline them.
class BookingRequestsScreen extends ConsumerWidget {
  const BookingRequestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final api = ref.watch(scheduleApiProvider);
    return Scaffold(
      appBar: AppTopBar(title: l('Online bookings', 'الحجوزات الإلكترونية')),
      body: PagedList<Appointment>(
        queryKey: 'pending',
        topics: const [Topic.appointments],
        load: (page) =>
            api.appointments(status: 'pending', dateFrom: cairoToday(), page: page),
        empty: EmptyState(
          icon: AppIcons.calendarCheck,
          title: l('Nothing to confirm', 'لا توجد حجوزات للتأكيد'),
          message: l('New online bookings appear here.', 'تظهر هنا الحجوزات الإلكترونية الجديدة.'),
        ),
        itemBuilder: (context, appointment) =>
            AppointmentTile(appointment, key: ValueKey(appointment.id), showDay: true),
      ),
    );
  }
}

/// Today's queue on its own, for a busy reception desk.
class QueueScreen extends ConsumerWidget {
  const QueueScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final viewer = ref.watch(viewerProvider);
    final queue = ref.watch(queueProvider);
    return AutoRefresh(
      topics: const [Topic.queue],
      child: AppPage(
        title: l('Today’s queue', 'قائمة انتظار اليوم'),
        onRefresh: () => ref.refresh(queueProvider.future),
        fab: viewer.runsQueue
            ? AddButton(l('Walk-in', 'بدون موعد'), onPressed: () => context.push('/walk-in'))
            : null,
        children: [
          AsyncView(
            value: queue,
            onRetry: () => ref.invalidate(queueProvider),
            builder: (entries) => entries.isEmpty
                ? EmptyState(
                    icon: AppIcons.hourglassMedium,
                    title: l('No one is waiting', 'لا أحد في الانتظار'),
                    message: l('Patients appear here once they are checked in.',
                        'يظهر المرضى هنا بعد تسجيل وصولهم.'),
                  )
                : QueueColumn(entries),
          ),
        ],
      ),
    );
  }
}

/// A week of days to tap, around the chosen one.
class DayStrip extends StatelessWidget {
  const DayStrip({required this.value, required this.onChanged, super.key});

  final DateTime value;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final today = dateOnly(cairoNow());
    // Egyptian weeks start on Saturday.
    final start = value.subtract(Duration(days: (value.weekday - DateTime.saturday) % 7));
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${l.month(value)} ${value.year}',
                style: context.text.titleMedium!.tint(AppColors.title),
              ),
            ),
            if (value != today)
              TextButton(
                onPressed: () => onChanged(today),
                child: Text(l.today, style: context.text.titleSmall!.tint(AppColors.accent)),
              ),
            IconButton(
              tooltip: l('Previous week', 'الأسبوع السابق'),
              onPressed: () => onChanged(value.subtract(const Duration(days: 7))),
              icon: const Icon(AppIcons.caretLeft, size: 18),
            ),
            IconButton(
              tooltip: l('Next week', 'الأسبوع التالي'),
              onPressed: () => onChanged(value.add(const Duration(days: 7))),
              icon: const Icon(AppIcons.caretRight, size: 18),
            ),
          ],
        ),
        Row(
          children: [
            for (final day in [for (var i = 0; i < 7; i++) start.add(Duration(days: i))])
              Expanded(
                child: _DayCell(
                  day: day,
                  selected: day == value,
                  isToday: day == today,
                  onTap: () => onChanged(day),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.selected,
    required this.isToday,
    required this.onTap,
  });

  final DateTime day;
  final bool selected;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Semantics(
      button: true,
      selected: selected,
      label: '${l.weekday(day)} ${l.day(day)}',
      excludeSemantics: true,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Material(
          color: selected ? AppColors.navy : Colors.transparent,
          borderRadius: const BorderRadius.all(Radii.md),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Gap.sm),
              child: Column(
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l.weekday(day),
                      style: context.text.labelSmall!
                          .tint(selected ? const Color(0xCCFFFFFF) : AppColors.muted),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${day.day}',
                    style: context.text.titleMedium!.tab
                        .tint(selected ? Colors.white : AppColors.ink),
                  ),
                  const SizedBox(height: 3),
                  SizedBox.square(
                    dimension: 5,
                    child: isToday
                        ? DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: selected ? Colors.white : AppColors.accent,
                            ),
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
