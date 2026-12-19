import 'dart:async';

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
import '../patients/patients_data.dart';
import 'schedule_data.dart';

/// Waits for a pause in typing before searching.
class Debouncer {
  Timer? _timer;

  void call(void Function() action) {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 350), action);
  }

  void cancel() => _timer?.cancel();
}

/// Searches the clinic's patients. Returns the one tapped, or null.
Future<Patient?> pickPatient(BuildContext context) => showModalBottomSheet<Patient>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: maxContentWidth),
      builder: (_) => const FractionallySizedBox(heightFactor: 0.94, child: _PatientPicker()),
    );

class _PatientPicker extends ConsumerStatefulWidget {
  const _PatientPicker();

  @override
  ConsumerState<_PatientPicker> createState() => _PatientPickerState();
}

class _PatientPickerState extends ConsumerState<_PatientPicker> {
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
    final api = ref.watch(patientsApiProvider);
    final canRegister = canAddPatients(ref.watch(viewerProvider).permissions);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(Gap.lg, Gap.md, Gap.sm, 0),
            child: Row(
              children: [
                Expanded(
                  child: SearchField(
                    hint: l('Name, phone or file number', 'الاسم أو الهاتف أو رقم الملف'),
                    onChanged: (value) => _debounce(() => setState(() => _search = value)),
                  ),
                ),
                IconButton(
                  tooltip: l.close,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(AppIcons.x, size: 20),
                ),
              ],
            ),
          ),
          Expanded(
            child: PagedList<Patient>(
              queryKey: _search,
              topics: const [Topic.patients],
              load: (page) => api.list(search: _search, byName: true, page: page),
              empty: EmptyState(
                title: l('No patient found', 'لا يوجد مريض بهذا البحث'),
                message:
                    l('Check the spelling or search by phone.', 'راجع الكتابة أو ابحث برقم الهاتف.'),
                icon: AppIcons.magnifyingGlass,
              ),
              header: [
                if (canRegister)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Gap.md),
                    child: AppButton(
                      l('New patient', 'مريض جديد'),
                      icon: AppIcons.userPlus,
                      kind: ButtonKind.secondary,
                      small: true,
                      onPressed: () async {
                        final created = await context.push<Patient>('/patients/new');
                        if (created != null && context.mounted) Navigator.of(context).pop(created);
                      },
                    ),
                  ),
              ],
              itemBuilder: (context, patient) => PatientRow(
                patient,
                onTap: () => Navigator.of(context).pop(patient),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Reception registers patients; doctors and managers can also edit them.
bool canAddPatients(Set<Permission> permissions) =>
    permissions.contains(Permission.registerPatients) ||
    permissions.contains(Permission.editPatients);

/// A patient in a list.
class PatientRow extends StatelessWidget {
  const PatientRow(this.patient, {required this.onTap, super.key});

  final Patient patient;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Avatar(patient.label(l)),
          const SizedBox(width: Gap.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  patient.label(l),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.titleSmall,
                ),
                Text(
                  [if (patient.about(l).isNotEmpty) patient.about(l), ?patient.phone].join('  ·  '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodySmall!.tab,
                ),
                if (patient.allergies.isNotEmpty || patient.isNew || patient.balance > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (patient.allergies.isNotEmpty)
                          Pill(
                            patient.allergies.join(l(', ', '، ')),
                            tone: Tone.danger,
                            icon: AppIcons.warningCircle,
                          ),
                        if (patient.isNew) Pill(l('New', 'جديد'), tone: Tone.info),
                        if (patient.balance > 0)
                          Pill(
                            '${l('Owes', 'عليه')} ${l.money(patient.balance)}',
                            tone: Tone.warning,
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: Gap.sm),
          const Icon(AppIcons.caretRight, size: 18, color: AppColors.muted),
        ],
      ),
    );
  }
}

/// The patient on a form: chosen already, or picked here.
class PatientField extends StatelessWidget {
  const PatientField({required this.name, required this.onPicked, super.key});

  final String? name;
  final ValueChanged<Patient> onPicked;

  @override
  Widget build(BuildContext context) => PickerField(
        label: context.l.patient,
        value: name,
        placeholder: context.l('Search patients', 'ابحث عن مريض'),
        icon: AppIcons.magnifyingGlass,
        onTap: () async {
          final patient = await pickPatient(context);
          if (patient != null) onPicked(patient);
        },
      );
}

/// Chooses a doctor.
class DoctorPicker extends ConsumerWidget {
  const DoctorPicker({required this.value, required this.onChanged, super.key});

  final String? value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    return FieldLabel(
      l.doctor,
      child: AsyncView(
        value: ref.watch(doctorsProvider),
        onRetry: () => ref.invalidate(doctorsProvider),
        loading: const LoadingRows(count: 1, height: 40),
        builder: (doctors) => doctors.isEmpty
            ? Notice(l('This clinic has no active doctor yet. Invite one from Team.',
                'لا يوجد طبيب نشط في العيادة بعد. أرسل دعوة من صفحة الفريق.'))
            : ChoiceRow<String>(
                options: {for (final doctor in doctors) doctor.id: doctor.label(l)},
                value: value,
                onChanged: onChanged,
              ),
      ),
    );
  }
}

/// Free times for a doctor on a day.
class SlotPicker extends ConsumerWidget {
  const SlotPicker({required this.query, required this.value, required this.onChanged, super.key});

  final SlotQuery query;
  final String? value;
  final void Function(String time, int duration) onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    return FieldLabel(
      l.time,
      child: AsyncView(
        value: ref.watch(slotsProvider(query)),
        onRetry: () => ref.invalidate(slotsProvider(query)),
        loading: const LoadingRows(count: 2, height: 40),
        builder: (day) {
          if (!day.slots.any((slot) => slot.available)) {
            return Notice(
              switch (day.closedReason) {
                'CLINIC_CLOSED' => l('The clinic is closed on this day. Choose another day.',
                    'العيادة مغلقة في هذا اليوم. اختر يومًا آخر.'),
                'DOCTOR_UNAVAILABLE' => l(
                    'The doctor is away on this day. Choose another day or doctor.',
                    'الطبيب غير متاح في هذا اليوم. اختر يومًا أو طبيبًا آخر.'),
                _ => l('No free time left on this day. Choose another day.',
                    'لا توجد مواعيد متاحة في هذا اليوم. اختر يومًا آخر.'),
              },
              tone: Tone.warning,
            );
          }
          return Wrap(
            spacing: Gap.sm,
            runSpacing: Gap.sm,
            children: [
              for (final slot in day.slots)
                ChoicePill(
                  label: l.clock(slot.time),
                  enabled: slot.available,
                  selected: slot.time == value,
                  onTap: () => onChanged(slot.time, day.duration),
                ),
            ],
          );
        },
      ),
    );
  }
}
