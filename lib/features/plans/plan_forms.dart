import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data.dart';
import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../widgets/basics.dart';
import '../../widgets/fields.dart';
import '../../widgets/page.dart';
import 'plans_data.dart';

/// Starts a series of sessions from a visit.
class PlanForm extends ConsumerStatefulWidget {
  const PlanForm({required this.visitId, super.key});

  final String visitId;

  @override
  ConsumerState<PlanForm> createState() => _PlanFormState();
}

class _PlanFormState extends ConsumerState<PlanForm> with Submitting {
  final _name = TextEditingController();
  final _note = TextEditingController();
  int _sessions = 4;
  String _cadence = 'weekly';
  DateTime _start = dateOnly(cairoNow()).add(const Duration(days: 7));

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = context.l;
    final messenger = ScaffoldMessenger.of(context);
    var unbooked = const <int>[];
    final ok = await submit(
      () async => unbooked = await ref.read(plansApiProvider).createPlan(
            visitId: widget.visitId,
            sessions: _sessions,
            cadence: _cadence,
            startDate: isoDay(_start),
            name: _name.text.trim().isEmpty ? null : _name.text.trim(),
            note: _note.text.trim().isEmpty ? null : _note.text.trim(),
          ),
      changes: const [Topic.plans, Topic.visits, Topic.appointments],
    );
    if (!ok || !mounted) return;
    Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(
      content: Text(unbooked.isEmpty
          ? l('Plan started and every session is booked', 'بدأت الخطة وتم حجز كل الجلسات')
          : l('Plan started. Sessions ${unbooked.join(', ')} found no free time, so book them by hand.',
              'بدأت الخطة. لا يوجد وقت متاح للجلسات ${unbooked.join('، ')}، احجزها يدويًا.')),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        submitNotice,
        AppField(
          label: l('Name', 'الاسم'),
          controller: _name,
          hint: l('Root canal', 'علاج عصب'),
          optional: true,
          maxLength: 120,
        ),
        FieldLabel(
          l('Sessions', 'عدد الجلسات'),
          child: QuantityStepper(
            value: _sessions,
            max: 52,
            onChanged: (value) => setState(() => _sessions = value),
          ),
        ),
        FieldLabel(
          l('How often', 'التكرار'),
          child: ChoiceRow<String>(
            options: {
              for (final cadence in ['weekly', 'biweekly', 'monthly'])
                cadence: cadenceLabel(l, cadence),
            },
            value: _cadence,
            onChanged: (value) => setState(() => _cadence = value),
          ),
        ),
        DateField(
          label: l('First session', 'أول جلسة'),
          value: _start,
          first: dateOnly(cairoNow()),
          onChanged: (day) => setState(() => _start = day),
        ),
        AppField(
          label: l.notes,
          controller: _note,
          kind: FieldKind.multiline,
          optional: true,
          maxLength: 2000,
        ),
        AppButton(l('Start the plan', 'بدء الخطة'), busy: busy, onPressed: _save),
      ],
    );
  }
}

/// Leaves a reminder for reception about a patient.
class FollowUpForm extends ConsumerStatefulWidget {
  const FollowUpForm({required this.patientId, required this.visitId, super.key});

  final String patientId;
  final String visitId;

  @override
  ConsumerState<FollowUpForm> createState() => _FollowUpFormState();
}

class _FollowUpFormState extends ConsumerState<FollowUpForm> with Submitting {
  final _form = GlobalKey<FormState>();
  final _reason = TextEditingController();
  final _note = TextEditingController();
  DateTime _due = dateOnly(cairoNow()).add(const Duration(days: 7));
  bool _needsBooking = true;

  @override
  void dispose() {
    _reason.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final l = context.l;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await submit(
      () => ref.read(plansApiProvider).createFollowUp(
            patientId: widget.patientId,
            visitId: widget.visitId,
            reason: _reason.text.trim(),
            dueDate: isoDay(_due),
            needsBooking: _needsBooking,
            note: _note.text.trim().isEmpty ? null : _note.text.trim(),
          ),
      changes: const [Topic.followUps],
    );
    if (!ok || !mounted) return;
    Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(content: Text(l('Follow-up added', 'تمت إضافة المتابعة'))));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          submitNotice,
          AppField(
            label: l.reason,
            controller: _reason,
            hint: l('Check the wound is healing', 'متابعة التئام الجرح'),
            maxLength: 500,
          ),
          DateField(
            label: l('Due by', 'قبل تاريخ'),
            value: _due,
            first: dateOnly(cairoNow()),
            onChanged: (day) => setState(() => _due = day),
          ),
          AppCard(
            padding: EdgeInsets.zero,
            child: SwitchRow(
              title: l('Needs a booking', 'تحتاج إلى موعد'),
              subtitle: l('Off if a phone call is enough', 'أوقفها إذا كانت مكالمة تكفي'),
              value: _needsBooking,
              onChanged: (value) => setState(() => _needsBooking = value),
            ),
          ),
          const SizedBox(height: 16),
          AppField(
            label: l.notes,
            controller: _note,
            kind: FieldKind.multiline,
            optional: true,
            maxLength: 2000,
          ),
          AppButton(l('Add follow-up', 'إضافة المتابعة'), busy: busy, onPressed: _save),
        ],
      ),
    );
  }
}
