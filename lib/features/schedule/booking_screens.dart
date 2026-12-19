import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/icons.dart';
import '../../core/ids.dart';
import '../../core/theme.dart';
import '../../widgets/basics.dart';
import '../../widgets/fields.dart';
import '../../widgets/page.dart';
import 'pickers.dart';
import 'schedule_data.dart';
import 'schedule_widgets.dart';

/// What a booking form can start with.
class BookingDraft {
  const BookingDraft({this.patientId, this.patientName, this.date, this.time, this.reason});

  final String? patientId;
  final String? patientName;
  final String? date;
  final String? time;
  final String? reason;
}

class BookScreen extends ConsumerStatefulWidget {
  const BookScreen({this.draft = const BookingDraft(), super.key});

  final BookingDraft draft;

  @override
  ConsumerState<BookScreen> createState() => _BookScreenState();
}

class _BookScreenState extends ConsumerState<BookScreen> with Submitting {
  final _id = newId();
  late final _reason = TextEditingController(text: widget.draft.reason);
  late String? _patientId = widget.draft.patientId;
  late String? _patientName = widget.draft.patientName;
  late DateTime _date = _startDate();
  late String? _time = widget.draft.time;
  String? _doctorId;
  int? _duration;

  DateTime _startDate() {
    final today = dateOnly(cairoNow());
    final asked = parseDay(widget.draft.date);
    return asked == null || asked.isBefore(today) ? today : asked;
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _book(String doctorId) async {
    final l = context.l;
    final ok = await submit(
      () async {
        // A time suggested by Synvera AI arrives without its length.
        final duration = _duration ??
            (await ref.read(scheduleApiProvider).slots(
                  (doctorId: doctorId, date: isoDay(_date), excludeAppointmentId: null),
                ))
                .duration;
        await ref.read(scheduleApiProvider).book(
              id: _id,
              patientId: _patientId!,
              doctorId: doctorId,
              date: isoDay(_date),
              time: _time!,
              duration: duration,
              reason: _reason.text.trim().isEmpty ? null : _reason.text.trim(),
            );
      },
      changes: queueTopics,
    );
    if (!ok || !mounted) return;
    showMessage(
      context,
      l('Booked: ${l.dayShort(_date)}, ${l.clock(_time)}',
          'تم الحجز: ${l.dayShort(_date)}، ${l.clock(_time)}'),
    );
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final doctorId = _doctorId ?? ref.watch(defaultDoctorProvider);
    final ready = _patientId != null && doctorId != null && _time != null;
    return AppPage(
      title: l('Book appointment', 'حجز موعد'),
      bottom: AppButton(
        _time == null
            ? l('Choose a time', 'اختر وقتًا')
            : l('Book ${l.clock(_time)}', 'احجز ${l.clock(_time)}'),
        busy: busy,
        onPressed: ready ? () => _book(doctorId) : null,
      ),
      children: [
        submitNotice,
        PatientField(
          name: _patientName,
          onPicked: (patient) => setState(() {
            _patientId = patient.id;
            _patientName = patient.label(l);
          }),
        ),
        DoctorPicker(
          value: doctorId,
          onChanged: (id) => setState(() {
            _doctorId = id;
            _time = null;
          }),
        ),
        DateField(
          label: l.date,
          value: _date,
          first: dateOnly(cairoNow()),
          onChanged: (day) => setState(() {
            _date = day;
            _time = null;
          }),
        ),
        if (doctorId != null)
          SlotPicker(
            query: (doctorId: doctorId, date: isoDay(_date), excludeAppointmentId: null),
            value: _time,
            onChanged: (time, duration) => setState(() {
              _time = time;
              _duration = duration;
            }),
          ),
        AppField(
          label: l.reason,
          controller: _reason,
          hint: l('Check-up, follow-up, pain', 'كشف، متابعة، ألم'),
          optional: true,
          maxLength: 500,
          action: TextInputAction.done,
        ),
      ],
    );
  }
}

class RescheduleScreen extends ConsumerStatefulWidget {
  const RescheduleScreen(this.appointment, {super.key});

  final Appointment appointment;

  @override
  ConsumerState<RescheduleScreen> createState() => _RescheduleScreenState();
}

class _RescheduleScreenState extends ConsumerState<RescheduleScreen> with Submitting {
  late String? _doctorId = widget.appointment.doctor.id;
  late DateTime _date = _startDate();
  String? _time;
  int _duration = 0;

  DateTime _startDate() {
    final today = dateOnly(cairoNow());
    final booked = parseDay(widget.appointment.date) ?? today;
    return booked.isBefore(today) ? today : booked;
  }

  Future<void> _save() async {
    final l = context.l;
    final name = widget.appointment.patient.label(l);
    final sure = await confirm(
      context,
      title: l('Move this booking?', 'تغيير الموعد؟'),
      message: l(
        '$name moves to ${l.dayShort(_date)}, ${l.clock(_time)}. Synvera may message them on WhatsApp.',
        'سيتم نقل موعد $name إلى ${l.dayShort(_date)}، ${l.clock(_time)}. قد يرسل سينفيرا رسالة واتساب للمريض.',
      ),
      action: l('Move booking', 'تغيير الموعد'),
    );
    if (!sure) return;
    final ok = await submit(
      () => ref.read(scheduleApiProvider).reschedule(
            widget.appointment.id,
            doctorId: _doctorId!,
            date: isoDay(_date),
            time: _time!,
            duration: _duration,
          ),
      changes: queueTopics,
    );
    if (!ok || !mounted) return;
    showMessage(context, l('Booking moved', 'تم تغيير الموعد'));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final a = widget.appointment;
    return AppPage(
      title: l('Reschedule', 'تغيير الموعد'),
      subtitle: a.patient.label(l),
      bottom: AppButton(
        l('Move booking', 'تغيير الموعد'),
        busy: busy,
        onPressed: _time == null || _doctorId == null ? null : _save,
      ),
      children: [
        submitNotice,
        Padding(
          padding: const EdgeInsets.only(bottom: Gap.lg),
          child: Notice(
            '${l('Now', 'الموعد الحالي')}: ${l.dayShortIso(a.date)}${l(', ', '، ')}${l.clock(a.time)}',
            icon: AppIcons.clock,
          ),
        ),
        DoctorPicker(
          value: _doctorId,
          onChanged: (id) => setState(() {
            _doctorId = id;
            _time = null;
          }),
        ),
        DateField(
          label: l.date,
          value: _date,
          first: dateOnly(cairoNow()),
          onChanged: (day) => setState(() {
            _date = day;
            _time = null;
          }),
        ),
        if (_doctorId != null)
          SlotPicker(
            query: (doctorId: _doctorId!, date: isoDay(_date), excludeAppointmentId: a.id),
            value: _time,
            onChanged: (time, duration) => setState(() {
              _time = time;
              _duration = duration;
            }),
          ),
      ],
    );
  }
}

/// Adds someone who came without a booking.
class WalkInScreen extends ConsumerStatefulWidget {
  const WalkInScreen({this.draft = const BookingDraft(), super.key});

  final BookingDraft draft;

  @override
  ConsumerState<WalkInScreen> createState() => _WalkInScreenState();
}

class _WalkInScreenState extends ConsumerState<WalkInScreen> with Submitting {
  final _id = newId();
  final _reason = TextEditingController();
  late String? _patientId = widget.draft.patientId;
  late String? _patientName = widget.draft.patientName;
  String? _doctorId;
  bool _urgent = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _add(String doctorId) async {
    final l = context.l;
    final ok = await submit(
      () => ref.read(scheduleApiProvider).walkIn(
            queueId: _id,
            patientId: _patientId!,
            doctorId: doctorId,
            urgent: _urgent,
            reason: _reason.text.trim().isEmpty ? null : _reason.text.trim(),
          ),
      changes: queueTopics,
    );
    if (!ok || !mounted) return;
    showMessage(context, l('Added to the queue', 'تمت الإضافة إلى قائمة الانتظار'));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final doctorId = _doctorId ?? ref.watch(defaultDoctorProvider);
    return AppPage(
      title: l('Walk-in', 'مريض بدون موعد'),
      subtitle: l('Takes the next free time today', 'يأخذ أول موعد متاح اليوم'),
      bottom: AppButton(
        l('Add to queue', 'إضافة إلى القائمة'),
        busy: busy,
        onPressed: _patientId == null || doctorId == null ? null : () => _add(doctorId),
      ),
      children: [
        submitNotice,
        PatientField(
          name: _patientName,
          onPicked: (patient) => setState(() {
            _patientId = patient.id;
            _patientName = patient.label(l);
          }),
        ),
        DoctorPicker(value: doctorId, onChanged: (id) => setState(() => _doctorId = id)),
        AppField(
          label: l.reason,
          controller: _reason,
          optional: true,
          maxLength: 500,
          action: TextInputAction.done,
        ),
        AppCard(
          padding: EdgeInsets.zero,
          child: SwitchRow(
            title: l('Urgent case', 'حالة عاجلة'),
            subtitle: l('Marked for everyone in the queue', 'تظهر للجميع في قائمة الانتظار'),
            value: _urgent,
            onChanged: (value) => setState(() => _urgent = value),
          ),
        ),
      ],
    );
  }
}
