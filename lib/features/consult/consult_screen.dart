import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data.dart';
import '../../core/error_text.dart';
import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/icons.dart';
import '../../core/json.dart';
import '../../core/permissions.dart';
import '../../core/session/session.dart';
import '../../core/theme.dart';
import '../../widgets/basics.dart';
import '../../widgets/fields.dart';
import '../../widgets/page.dart';
import '../../widgets/patient_card.dart';
import '../../widgets/states.dart';
import '../patients/patients_data.dart';
import '../plans/plan_forms.dart';
import '../schedule/booking_screens.dart';
import 'charges.dart';
import 'consult_data.dart';

enum _Step { checkup, record, treatment, next }

/// Form fields, with their column in the database and their name in the API.
const _checkupFields = {
  'chiefComplaint': 'chief_complaint',
  'temperature': 'temperature',
  'bloodPressure': 'blood_pressure',
  'pulse': 'pulse',
  'respiratoryRate': 'respiratory_rate',
  'spo2': 'spo2',
  'bloodSugar': 'blood_sugar',
  'height': 'height',
  'weight': 'weight',
};
const _recordFields = {
  'presentIllnessHistory': 'present_illness_history',
  'physicalExamination': 'physical_examination',
  'diagnosis': 'diagnosis',
  'notes': 'notes',
};

/// The doctor's open visit, from vitals to the invoice.
class ConsultScreen extends ConsumerWidget {
  const ConsultScreen({required this.visitId, required this.patientId, super.key});

  final String visitId;
  final String patientId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final encounter = ref.watch(encounterProvider(visitId));
    final file = ref.watch(patientFileProvider(patientId));
    // Typed text lives in the form, so wait for what is already saved.
    if (encounter.hasValue && file.hasValue) {
      return _Consult(
        visitId: visitId,
        patient: file.requireValue.patient,
        encounter: encounter.requireValue,
      );
    }
    final error = encounter.error ?? file.error;
    return AppPage(
      title: context.l('Visit', 'الكشف'),
      children: [
        if (error == null)
          const LoadingRows()
        else
          ErrorState(
            error: error,
            onRetry: () {
              ref
                ..invalidate(encounterProvider(visitId))
                ..invalidate(patientFileProvider(patientId));
            },
          ),
      ],
    );
  }
}

class _Consult extends ConsumerStatefulWidget {
  const _Consult({required this.visitId, required this.patient, required this.encounter});

  final String visitId;
  final Patient patient;
  final Encounter encounter;

  @override
  ConsumerState<_Consult> createState() => _ConsultState();
}

class _ConsultState extends ConsumerState<_Consult> with Submitting {
  _Step _step = _Step.checkup;
  late final _checkup = _controllers(_checkupFields, widget.encounter.checkup);
  late final _record = _controllers(_recordFields, widget.encounter.record);
  final _dirty = <_Step>{};
  Timer? _autosave;
  Future<void>? _saving;
  Object? _saveError;

  Map<String, TextEditingController> _controllers(Map<String, String> fields, Json saved) => {
        for (final entry in fields.entries)
          entry.key: TextEditingController(text: saved.str(entry.value)),
      };

  @override
  void dispose() {
    _autosave?.cancel();
    for (final field in [..._checkup.values, ..._record.values]) {
      field.dispose();
    }
    super.dispose();
  }

  void _edited(_Step step) {
    setState(() => _dirty.add(step));
    _autosave?.cancel();
    _autosave = Timer(const Duration(milliseconds: 1500), () => unawaited(_save()));
  }

  /// Saves whatever was typed since the last save. Returns false if it failed.
  Future<bool> _save() async {
    _autosave?.cancel();
    await _saving;
    if (!mounted || _dirty.isEmpty) return _saveError == null;
    final steps = {..._dirty};
    final api = ref.read(consultApiProvider);
    Map<String, String> values(Map<String, TextEditingController> fields) =>
        {for (final entry in fields.entries) entry.key: entry.value.text.trim()};
    final work = Future.wait([
      if (steps.contains(_Step.checkup)) api.saveCheckup(widget.visitId, values(_checkup)),
      if (steps.contains(_Step.record)) api.saveRecord(widget.visitId, values(_record)),
    ]);
    setState(() {
      _dirty.clear();
      _saveError = null;
      _saving = work.then((_) {}, onError: (_) {});
    });
    Object? failure;
    try {
      await work;
    } on Object catch (error) {
      failure = error;
    }
    if (mounted) {
      setState(() {
        _saving = null;
        _saveError = failure;
        if (failure != null) _dirty.addAll(steps);
      });
    }
    return failure == null;
  }

  Future<void> _finish() async {
    final l = context.l;
    final encounter = widget.encounter;
    if (encounter.procedures.isEmpty) {
      setState(() => _step = _Step.treatment);
      showMessage(context, l('Add at least one procedure before finishing the visit.',
          'أضف إجراءً واحدًا على الأقل قبل إنهاء الكشف.'));
      return;
    }
    final sure = await confirm(
      context,
      title: l('Finish this visit?', 'إنهاء الكشف؟'),
      message: l(
        'An invoice of ${l.money(encounter.total)} goes to reception and the patient leaves the queue.',
        'سيتم إصدار فاتورة بمبلغ ${l.money(encounter.total)} للاستقبال ويخرج المريض من قائمة الانتظار.',
      ),
      action: l('Finish visit', 'إنهاء الكشف'),
    );
    if (!sure || !mounted) return;
    if (!await _save() || !mounted) return;
    String? invoiceId;
    final done = await submit(
      () async => invoiceId = await ref.read(consultApiProvider).finish(
            widget.visitId,
            patientId: widget.patient.id,
            diagnosis: _record['diagnosis']!.text.trim(),
            complaint: _checkup['chiefComplaint']!.text.trim(),
          ),
      changes: const [Topic.visits, Topic.queue, Topic.appointments, Topic.billing, Topic.patients],
    );
    if (!done || !mounted) return;
    showMessage(context, l('Visit finished', 'تم إنهاء الكشف'));
    if (invoiceId != null && ref.read(viewerProvider).can(Permission.viewBilling)) {
      context.pushReplacement('/invoice/$invoiceId');
    } else {
      context.pop();
    }
  }

  Future<void> _leave() async {
    if (await _save()) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    if (!mounted) return;
    final l = context.l;
    final leave = await confirm(
      context,
      title: l('Leave without saving?', 'الخروج بدون حفظ؟'),
      message: l('The latest notes did not reach Synvera. They will be lost if you leave.',
          'لم يتم حفظ آخر الملاحظات. ستفقدها إذا خرجت الآن.'),
      action: l('Leave', 'خروج'),
      danger: true,
    );
    if (leave && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final encounter = widget.encounter;
    final charges = encounter.procedures.length + encounter.supplies.length + encounter.medicines.length;
    return PopScope(
      canPop: _dirty.isEmpty && _saving == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_leave());
      },
      child: AppPage(
        title: l('Visit', 'الكشف'),
        subtitle: _saving != null
            ? l('Saving', 'جارٍ الحفظ')
            : _dirty.isNotEmpty
                ? l('Not saved yet', 'لم يُحفظ بعد')
                : l('Saved', 'محفوظ'),
        bottom: AppButton(
          encounter.total > 0
              ? '${l('Finish visit', 'إنهاء الكشف')}  ·  ${l.money(encounter.total)}'
              : l('Finish visit', 'إنهاء الكشف'),
          busy: busy,
          onPressed: _finish,
        ),
        children: [
          PatientCard(
            patient: widget.patient,
            onTap: () => context.push('/patient/${widget.patient.id}'),
          ),
          const SizedBox(height: Gap.lg),
          submitNotice,
          if (_saveError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: Gap.md),
              child: Notice(
                errorText(l, _saveError!),
                tone: Tone.danger,
                action: l('Save again', 'حفظ مرة أخرى'),
                onAction: _save,
              ),
            ),
          FilterBar<_Step>(
            options: {
              _Step.checkup: l('Check-up', 'الفحص'),
              _Step.record: l('Diagnosis', 'التشخيص'),
              _Step.treatment: l('Treatment', 'العلاج'),
              _Step.next: l('Next steps', 'المتابعة'),
            },
            counts: {if (charges > 0) _Step.treatment: charges},
            value: _step,
            onChanged: (step) {
              setState(() => _step = step);
              unawaited(_save());
            },
          ),
          const SizedBox(height: Gap.xl),
          ...switch (_step) {
            _Step.checkup => _checkupForm(l),
            _Step.record => _recordForm(l),
            _Step.treatment => [
                ChargesEditor(
                  visitId: widget.visitId,
                  encounter: encounter,
                  diagnosis: _record['diagnosis']!.text.trim(),
                ),
              ],
            _Step.next => _nextSteps(l),
          },
        ],
      ),
    );
  }

  Widget _reading(String key, String label, {String? unit, String? hint}) => AppField(
        key: ValueKey(key),
        label: label,
        controller: _checkup[key]!,
        kind: FieldKind.reading,
        suffix: unit,
        hint: hint,
        optional: true,
        showOptional: false,
        maxLength: 20,
        onChanged: (_) => _edited(_Step.checkup),
      );

  List<Widget> _checkupForm(L10n l) {
    final height = double.tryParse(_checkup['height']!.text);
    final weight = double.tryParse(_checkup['weight']!.text);
    final bmi = height != null && weight != null && height > 50
        ? weight / ((height / 100) * (height / 100))
        : null;
    final readings = [
      _reading('bloodPressure', l('Blood pressure', 'ضغط الدم'), hint: '120/80'),
      _reading('pulse', l('Pulse', 'النبض'), unit: l('bpm', 'ن/د')),
      _reading('temperature', l('Temperature', 'الحرارة'), unit: '°C'),
      _reading('spo2', l('Oxygen', 'الأكسجين'), unit: '%'),
      _reading('respiratoryRate', l('Breaths', 'معدل التنفس'), unit: l('/min', '/د')),
      _reading('bloodSugar', l('Blood sugar', 'سكر الدم'), unit: 'mg/dL'),
      _reading('weight', l('Weight', 'الوزن'), unit: l('kg', 'كجم')),
      _reading('height', l('Height', 'الطول'), unit: l('cm', 'سم')),
    ];
    return [
      AppField(
        key: const ValueKey('chiefComplaint'),
        label: l('Main complaint', 'الشكوى الرئيسية'),
        controller: _checkup['chiefComplaint']!,
        kind: FieldKind.multiline,
        optional: true,
        showOptional: false,
        maxLength: 1000,
        onChanged: (_) => _edited(_Step.checkup),
      ),
      for (var i = 0; i < readings.length; i += 2)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: readings[i]),
            const SizedBox(width: Gap.md),
            Expanded(child: readings[i + 1]),
          ],
        ),
      if (bmi != null)
        DetailRow(l('Body mass index', 'مؤشر كتلة الجسم'), formatNumber(bmi, maxDecimals: 1)),
    ];
  }

  List<Widget> _recordForm(L10n l) {
    Widget field(String key, String label, {bool short = false}) => AppField(
          key: ValueKey(key),
          label: label,
          controller: _record[key]!,
          kind: short ? FieldKind.text : FieldKind.multiline,
          optional: true,
          showOptional: false,
          maxLength: short ? 500 : 2000,
          onChanged: (_) => _edited(_Step.record),
        );
    return [
      field('presentIllnessHistory', l('History of this illness', 'تاريخ الشكوى الحالية')),
      field('physicalExamination', l('Examination', 'الفحص الإكلينيكي')),
      field('diagnosis', l('Diagnosis', 'التشخيص'), short: true),
      field('notes', l.notes),
    ];
  }

  List<Widget> _nextSteps(L10n l) {
    final encounter = widget.encounter;
    final draft = BookingDraft(
      patientId: widget.patient.id,
      patientName: widget.patient.label(l),
      reason: l('Follow-up', 'متابعة'),
    );
    final plan = encounter.planId;
    return [
      RowGroup(
        children: [
          LinkRow(
            icon: AppIcons.calendarPlus,
            title: l('Book the next visit', 'حجز الزيارة القادمة'),
            subtitle: l('Choose a day and time now', 'اختر اليوم والوقت الآن'),
            onTap: () => context.push('/book', extra: draft),
          ),
          LinkRow(
            icon: AppIcons.listChecks,
            title: l('Ask reception to follow up', 'طلب متابعة من الاستقبال'),
            subtitle: l('A reminder to call or book by a date', 'تذكير بالاتصال أو الحجز قبل تاريخ محدد'),
            onTap: () => showAppSheet<void>(
              context,
              title: l('Follow-up', 'متابعة'),
              builder: (_) => FollowUpForm(patientId: widget.patient.id, visitId: widget.visitId),
            ),
          ),
          if (plan != null)
            LinkRow(
              icon: AppIcons.clipboardText,
              title: encounter.planName ?? l('Treatment plan', 'خطة علاج'),
              subtitle: l('${encounter.planSessions} sessions', '${encounter.planSessions} جلسات'),
              onTap: () => context.push('/plan/$plan'),
            )
          else
            LinkRow(
              icon: AppIcons.clipboardText,
              title: l('Start a treatment plan', 'بدء خطة علاج'),
              subtitle: l('A series of sessions booked ahead', 'سلسلة جلسات محجوزة مسبقًا'),
              onTap: () => showAppSheet<void>(
                context,
                title: l('Treatment plan', 'خطة علاج'),
                builder: (_) => PlanForm(visitId: widget.visitId),
              ),
            ),
          LinkRow(
            icon: AppIcons.pill,
            title: l('Write a prescription', 'كتابة روشتة'),
            subtitle: l('For medicines bought outside the clinic', 'لأدوية تُشترى من خارج العيادة'),
            onTap: () => context.push('/prescriptions/new', extra: draft),
          ),
        ],
      ),
    ];
  }
}

/// A past visit, read only.
class VisitSummaryScreen extends ConsumerWidget {
  const VisitSummaryScreen({required this.visitId, required this.patientId, super.key});

  final String visitId;
  final String patientId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final provider = encounterProvider(visitId);
    final file = ref.watch(patientFileProvider(patientId)).value;
    final visit = file?.visits.where((visit) => visit.id == visitId).firstOrNull;
    final invoice = ref.watch(viewerProvider).can(Permission.viewBilling)
        ? file?.invoices.where((invoice) => invoice.visitId == visitId).firstOrNull
        : null;
    return AppPage(
      title: l('Visit', 'الزيارة'),
      subtitle: [
        ?file?.patient.label(l),
        if (visit != null) l.dayIso(visit.date),
      ].join('  ·  '),
      onRefresh: () => ref.refresh(provider.future),
      children: [
        AsyncView(
          value: ref.watch(provider),
          onRetry: () => ref.invalidate(provider),
          builder: (encounter) => _VisitSummary(encounter, visit),
        ),
        if (invoice != null)
          Padding(
            padding: const EdgeInsets.only(top: Gap.lg),
            child: RowGroup(
              children: [
                LinkRow(
                  icon: AppIcons.receipt,
                  title: l('Invoice', 'الفاتورة'),
                  subtitle: invoice.status.label(l),
                  trailing: Text(l.money(invoice.amount), style: context.text.titleSmall!.tab),
                  onTap: () => context.push('/invoice/${invoice.id}'),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _VisitSummary extends StatelessWidget {
  const _VisitSummary(this.encounter, this.visit);

  final Encounter encounter;
  final VisitRecord? visit;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final c = encounter.checkup;
    final r = encounter.record;
    final notes = [
      (l('Main complaint', 'الشكوى الرئيسية'), c.str('chief_complaint') ?? visit?.complaint),
      (l('History of this illness', 'تاريخ الشكوى الحالية'), r.str('present_illness_history')),
      (l('Examination', 'الفحص الإكلينيكي'), r.str('physical_examination')),
      (l('Diagnosis', 'التشخيص'), r.str('diagnosis') ?? visit?.diagnosis),
      (l.notes, r.str('notes')),
    ].where((entry) => entry.$2 != null).toList();
    final readings = [
      (l('Blood pressure', 'ضغط الدم'), c.str('blood_pressure')),
      (l('Pulse', 'النبض'), c.str('pulse')),
      (l('Temperature', 'الحرارة'), c.str('temperature')),
      (l('Oxygen', 'الأكسجين'), c.str('spo2')),
      (l('Breaths', 'معدل التنفس'), c.str('respiratory_rate')),
      (l('Blood sugar', 'سكر الدم'), c.str('blood_sugar')),
      (l('Weight', 'الوزن'), c.str('weight')),
      (l('Height', 'الطول'), c.str('height')),
    ].where((entry) => entry.$2 != null).toList();
    final charges = [...encounter.procedures, ...encounter.supplies, ...encounter.medicines];
    if (notes.isEmpty && readings.isEmpty && charges.isEmpty) {
      return EmptyState(
        icon: AppIcons.notebook,
        title: l('Nothing was recorded in this visit', 'لم يُسجل شيء في هذه الزيارة'),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (notes.isNotEmpty)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (index, (label, value)) in notes.indexed) ...[
                  if (index > 0) const SizedBox(height: Gap.md),
                  Text(label, style: context.text.labelMedium),
                  const SizedBox(height: 2),
                  TypedText(value!, style: context.text.bodyMedium),
                ],
              ],
            ),
          ),
        if (readings.isNotEmpty) ...[
          SectionHeader(l('Check-up', 'الفحص')),
          AppCard(
            child: Column(
              children: [
                for (final (label, value) in readings) DetailRow(label, value!, ltr: true),
              ],
            ),
          ),
        ],
        if (charges.isNotEmpty) ...[
          SectionHeader(l('Treatment', 'العلاج')),
          RowGroup(
            children: [
              for (final line in charges)
                LinkRow(
                  title: line.name,
                  subtitle: [
                    if (line.instructions.isNotEmpty) line.instructions,
                    if (line.quantity > 1) '× ${line.quantity}',
                  ].join('  ·  '),
                  trailing: Text(l.money(line.total), style: context.text.titleSmall!.tab),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
