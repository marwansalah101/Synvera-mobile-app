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
import '../../widgets/fields.dart';
import '../../widgets/page.dart';
import '../../widgets/states.dart';
import '../patients/patients_data.dart';
import '../schedule/booking_screens.dart';
import '../schedule/pickers.dart';
import 'prescription_widgets.dart';
import 'prescriptions_data.dart';

class PrescriptionsScreen extends ConsumerStatefulWidget {
  const PrescriptionsScreen({super.key});

  @override
  ConsumerState<PrescriptionsScreen> createState() => _PrescriptionsScreenState();
}

class _PrescriptionsScreenState extends ConsumerState<PrescriptionsScreen> {
  final _debounce = Debouncer();
  String _search = '';

  @override
  void dispose() {
    _debounce.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final viewer = ref.watch(viewerProvider);
    final api = ref.watch(prescriptionsApiProvider);
    final doctorId = viewer.isDoctor && !viewer.isAdmin ? viewer.id : null;
    return Scaffold(
      appBar: AppTopBar(title: l('Prescriptions', 'الروشتات')),
      floatingActionButton: viewer.can(Permission.sendPrescriptions)
          ? AddButton(
              l('New prescription', 'روشتة جديدة'),
              onPressed: () => context.push('/prescriptions/new'),
            )
          : null,
      body: PagedList<Prescription>(
        queryKey: _search,
        topics: const [Topic.prescriptions],
        bottomPadding: 96,
        load: (page) => api.list(search: _search, doctorId: doctorId, page: page),
        header: [
          SearchField(
            hint: l('Patient name or phone', 'اسم المريض أو هاتفه'),
            onChanged: (value) => _debounce(() => setState(() => _search = value)),
          ),
          const SizedBox(height: Gap.lg),
        ],
        empty: EmptyState(
          icon: AppIcons.pill,
          title: _search.isEmpty
              ? l('No prescriptions yet', 'لا توجد روشتات بعد')
              : l('Nothing matches this search', 'لا توجد نتائج لهذا البحث'),
        ),
        itemBuilder: (context, item) => PrescriptionTile(item, key: ValueKey(item.id)),
      ),
    );
  }
}

class _Line {
  _Line([Medication? medication])
      : name = TextEditingController(text: medication?.name),
        dose = TextEditingController(text: medication?.dose),
        frequency = TextEditingController(text: medication?.frequency),
        duration = TextEditingController(text: medication?.duration),
        notes = TextEditingController(text: medication?.notes);

  final TextEditingController name;
  final TextEditingController dose;
  final TextEditingController frequency;
  final TextEditingController duration;
  final TextEditingController notes;

  Medication get medication => Medication(
        name: name.text.trim(),
        dose: dose.text.trim(),
        frequency: frequency.text.trim(),
        duration: duration.text.trim(),
        notes: notes.text.trim(),
      );

  void dispose() {
    for (final field in [name, dose, frequency, duration, notes]) {
      field.dispose();
    }
  }
}

/// Writes a prescription, or edits one.
class PrescriptionFormScreen extends ConsumerStatefulWidget {
  const PrescriptionFormScreen({this.existing, this.draft = const BookingDraft(), super.key});

  final Prescription? existing;
  final BookingDraft draft;

  @override
  ConsumerState<PrescriptionFormScreen> createState() => _PrescriptionFormScreenState();
}

class _PrescriptionFormScreenState extends ConsumerState<PrescriptionFormScreen> with Submitting {
  final _form = GlobalKey<FormState>();
  late final _id = widget.existing?.id ?? newId();
  late String? _patientId = widget.existing?.patient.id ?? widget.draft.patientId;
  late String? _patientName = widget.draft.patientName;
  late final _diagnosis = TextEditingController(text: widget.existing?.diagnosis);
  late final _followup = TextEditingController(text: widget.existing?.followup);
  late final _lines = [
    for (final medication in widget.existing?.medications ?? const <Medication>[]) _Line(medication),
    if (widget.existing == null) _Line(),
  ];

  @override
  void dispose() {
    _diagnosis.dispose();
    _followup.dispose();
    for (final line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final l = context.l;
    if (!_form.currentState!.validate()) return;
    final ok = await submit(
      () => ref.read(prescriptionsApiProvider).save(
            id: _id,
            isNew: widget.existing == null,
            patientId: _patientId!,
            date: cairoToday(),
            medications: [for (final line in _lines) line.medication],
            diagnosis: _diagnosis.text.trim(),
            followup: _followup.text.trim(),
          ),
      changes: const [Topic.prescriptions],
    );
    if (!ok || !mounted) return;
    showMessage(
      context,
      l('Prescription saved. Open it to send it on WhatsApp.',
          'تم حفظ الروشتة. افتحها لإرسالها عبر واتساب.'),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final patientId = _patientId;
    // A prescription is where an allergy matters most.
    final allergies = patientId == null
        ? const <String>[]
        : ref.watch(patientFileProvider(patientId)).value?.patient.allergies ?? const [];
    return AppPage(
      title: widget.existing == null
          ? l('New prescription', 'روشتة جديدة')
          : l('Edit prescription', 'تعديل الروشتة'),
      subtitle: widget.existing?.patient.label(l),
      bottom: AppButton(
        l('Save prescription', 'حفظ الروشتة'),
        busy: busy,
        onPressed: patientId == null ? null : _save,
      ),
      children: [
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              submitNotice,
              if (widget.existing == null)
                PatientField(
                  name: _patientName,
                  onPicked: (patient) => setState(() {
                    _patientId = patient.id;
                    _patientName = patient.label(l);
                  }),
                ),
              if (allergies.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: Gap.lg),
                  child: Notice(
                    '${l('Allergy', 'حساسية')}: ${allergies.join(l(', ', '، '))}',
                    tone: Tone.danger,
                  ),
                ),
              AppField(
                label: l('Diagnosis', 'التشخيص'),
                controller: _diagnosis,
                optional: true,
                maxLength: 1000,
              ),
              for (final (index, line) in _lines.indexed)
                Padding(
                  key: ObjectKey(line),
                  padding: const EdgeInsets.only(bottom: Gap.md),
                  child: _lineCard(l, index, line),
                ),
              AppButton(
                l('Add another medicine', 'إضافة دواء آخر'),
                icon: AppIcons.plus,
                kind: ButtonKind.secondary,
                small: true,
                onPressed: () => setState(() => _lines.add(_Line())),
              ),
              const SizedBox(height: Gap.xl),
              AppField(
                label: l('Instructions for the patient', 'تعليمات للمريض'),
                controller: _followup,
                kind: FieldKind.multiline,
                hint: l('Come back after one week', 'المراجعة بعد أسبوع'),
                optional: true,
                maxLength: 500,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _lineCard(L10n l, int index, _Line line) {
    Widget small(String label, TextEditingController controller, String hint) => AppField(
          label: label,
          controller: controller,
          hint: hint,
          optional: true,
          showOptional: false,
          maxLength: 100,
        );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l('Medicine ${index + 1}', 'دواء ${index + 1}'),
                  style: context.text.labelMedium,
                ),
              ),
              if (_lines.length > 1)
                IconButton(
                  tooltip: l('Remove', 'إزالة'),
                  onPressed: () => setState(() => _lines.remove(line)),
                  icon: const Icon(AppIcons.x, size: 18, color: AppColors.muted),
                ),
            ],
          ),
          AppField(
            label: l('Name and strength', 'الاسم والتركيز'),
            controller: line.name,
            hint: l('Panadol 500 mg', 'بنادول 500 مجم'),
            maxLength: 200,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: small(l('Dose', 'الجرعة'), line.dose, l('1 tablet', 'قرص'))),
              const SizedBox(width: Gap.md),
              Expanded(
                child: small(l('How often', 'التكرار'), line.frequency, l('Twice a day', 'مرتين يوميًا')),
              ),
            ],
          ),
          small(l('For how long', 'المدة'), line.duration, l('5 days', '5 أيام')),
          AppField(
            label: l.notes,
            controller: line.notes,
            hint: l('After food', 'بعد الأكل'),
            optional: true,
            showOptional: false,
            maxLength: 1000,
          ),
        ],
      ),
    );
  }
}
