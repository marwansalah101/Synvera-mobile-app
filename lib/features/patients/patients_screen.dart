import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data.dart';
import '../../core/i18n.dart';
import '../../core/icons.dart';
import '../../core/ids.dart';
import '../../core/session/session.dart';
import '../../core/theme.dart';
import '../../widgets/basics.dart';
import '../../widgets/fields.dart';
import '../../widgets/page.dart';
import '../../widgets/states.dart';
import '../schedule/pickers.dart';
import 'patients_data.dart';

class PatientsScreen extends ConsumerStatefulWidget {
  const PatientsScreen({super.key});

  @override
  ConsumerState<PatientsScreen> createState() => _PatientsScreenState();
}

class _PatientsScreenState extends ConsumerState<PatientsScreen> {
  final _debounce = Debouncer();
  String _search = '';
  String _flag = 'all';
  Map<String, int> _counts = const {};

  @override
  void dispose() {
    _debounce.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final api = ref.watch(patientsApiProvider);
    final canAdd = canAddPatients(ref.watch(viewerProvider).permissions);
    return Scaffold(
      appBar: AppTopBar(title: l('Patients', 'المرضى')),
      floatingActionButton: canAdd
          ? AddButton(
              l('New patient', 'مريض جديد'),
              icon: AppIcons.userPlus,
              onPressed: () async {
                final created = await context.push<Patient>('/patients/new');
                if (created != null && context.mounted) await context.push('/patient/${created.id}');
              },
            )
          : null,
      body: PagedList<Patient>(
        queryKey: (_search, _flag),
        topics: const [Topic.patients],
        bottomPadding: 96,
        load: (page) => api.list(search: _search, flag: _flag, page: page),
        onLoaded: (page) => _counts = (page as PatientPage).counts,
        header: [
          SearchField(
            hint: l('Name, phone or file number', 'الاسم أو الهاتف أو رقم الملف'),
            onChanged: (value) => _debounce(() => setState(() => _search = value)),
          ),
          const SizedBox(height: Gap.md),
          FilterBar<String>(
            options: {
              'all': l.all,
              'new': l('New', 'جدد'),
              'allergy': l('Allergies', 'حساسية'),
              'chronic': l('Chronic', 'أمراض مزمنة'),
            },
            counts: _counts,
            value: _flag,
            onChanged: (flag) => setState(() => _flag = flag),
          ),
          const SizedBox(height: Gap.lg),
        ],
        empty: _search.isEmpty && _flag == 'all'
            ? EmptyState(
                icon: AppIcons.usersThree,
                title: l('No patients yet', 'لا يوجد مرضى بعد'),
                message: l('Add the first patient to start booking.', 'أضف أول مريض لتبدأ الحجز.'),
              )
            : EmptyState(
                icon: AppIcons.magnifyingGlass,
                title: l('No patient found', 'لا يوجد مريض بهذا البحث'),
                message:
                    l('Check the spelling or search by phone.', 'راجع الكتابة أو ابحث برقم الهاتف.'),
              ),
        itemBuilder: (context, patient) => PatientRow(
          patient,
          key: ValueKey(patient.id),
          onTap: () => context.push('/patient/${patient.id}'),
        ),
      ),
    );
  }
}

/// Adds a patient, or edits one.
class PatientFormScreen extends ConsumerStatefulWidget {
  const PatientFormScreen({this.patient, super.key});

  final Patient? patient;

  @override
  ConsumerState<PatientFormScreen> createState() => _PatientFormScreenState();
}

class _PatientFormScreenState extends ConsumerState<PatientFormScreen> with Submitting {
  final _id = newId();
  final _form = GlobalKey<FormState>();
  late final _nameAr = TextEditingController(text: widget.patient?.nameAr);
  late final _name = TextEditingController(text: widget.patient?.name);
  late final _phone = TextEditingController(text: widget.patient?.phone);
  late final _age = TextEditingController(text: widget.patient?.age?.toString());
  late final _nationalId = TextEditingController(text: widget.patient?.nationalId);
  late final _notes = TextEditingController(text: widget.patient?.notes);
  final _allergiesKey = GlobalKey<TagsFieldState>();
  final _chronicKey = GlobalKey<TagsFieldState>();
  final _medicationsKey = GlobalKey<TagsFieldState>();
  late List<String> _allergies = widget.patient?.allergies ?? const [];
  late List<String> _chronic = widget.patient?.chronic ?? const [];
  late List<String> _medications = widget.patient?.medications ?? const [];
  late String? _gender = widget.patient?.gender;
  late String? _bloodType = widget.patient?.bloodType;

  /// The API takes letters only, in Arabic or Latin script.
  static final _letters = RegExp("^[A-Za-z\u00C0-\u024F\u0600-\u06FF\\s'’-]+\$");

  @override
  void dispose() {
    for (final field in [_nameAr, _name, _phone, _age, _nationalId, _notes]) {
      field.dispose();
    }
    super.dispose();
  }

  String? _validName(String value) => _letters.hasMatch(value)
      ? null
      : context.l('Use letters only, without numbers or dots',
          'استخدم حروفًا فقط بدون أرقام أو نقاط');

  Future<void> _save() async {
    final l = context.l;
    if (!_form.currentState!.validate()) return;
    if (_name.text.trim().isEmpty && _nameAr.text.trim().isEmpty) {
      showMessage(context, l('Enter the patient’s name.', 'أدخل اسم المريض.'));
      return;
    }
    String? text(TextEditingController field) =>
        field.text.trim().isEmpty ? null : field.text.trim();
    final data = <String, dynamic>{
      'name': text(_name),
      'name_ar': text(_nameAr),
      'phone': _phone.text.trim(),
      'age': int.tryParse(_age.text),
      'gender': _gender,
      'blood_type': _bloodType,
      'allergies': _allergiesKey.currentState!.commit(),
      'chronic': _chronicKey.currentState!.commit(),
      'daily_medications': _medicationsKey.currentState!.commit(),
      'national_id': text(_nationalId),
      'notes': text(_notes),
    };
    final api = ref.read(patientsApiProvider);
    final editing = widget.patient;
    Patient? created;
    final ok = await submit(
      () async {
        if (editing == null) {
          created = await api.create({'id': _id, ...data});
        } else {
          await api.update(editing.id, data);
        }
      },
      changes: const [Topic.patients],
    );
    if (!ok || !mounted) return;
    showMessage(context, l('Patient saved', 'تم حفظ بيانات المريض'));
    context.pop(created);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final nameAr = AppField(
      label: l('Name in Arabic', 'الاسم بالعربية'),
      controller: _nameAr,
      optional: true,
      maxLength: 100,
      validator: _validName,
    );
    final name = AppField(
      label: l('Name in English', 'الاسم بالإنجليزية'),
      controller: _name,
      optional: true,
      maxLength: 100,
      validator: _validName,
    );
    return AppPage(
      title: widget.patient == null ? l('New patient', 'مريض جديد') : l('Edit patient', 'تعديل المريض'),
      bottom: AppButton(l('Save patient', 'حفظ المريض'), busy: busy, onPressed: _save),
      children: [
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              submitNotice,
              Padding(
                padding: const EdgeInsets.only(bottom: Gap.md),
                child: Text(
                  l('One name is enough, in either language.', 'يكفي اسم واحد بأي لغة.'),
                  style: context.text.bodySmall,
                ),
              ),
              if (l.arabic) ...[nameAr, name] else ...[name, nameAr],
              AppField(
                label: l.phone,
                controller: _phone,
                kind: FieldKind.phone,
                hint: '01012345678',
                maxLength: 11,
                validator: (value) => isEgyptianMobile(value)
                    ? null
                    : l('Enter 11 digits starting with 010, 011, 012 or 015',
                        'أدخل 11 رقمًا تبدأ بـ 010 أو 011 أو 012 أو 015'),
              ),
              AppField(
                label: l('Age', 'السن'),
                controller: _age,
                kind: FieldKind.number,
                optional: true,
                maxLength: 3,
                validator: (value) {
                  final age = int.tryParse(value) ?? 0;
                  return age < 1 || age > 120 ? l('Between 1 and 120', 'من 1 إلى 120') : null;
                },
              ),
              FieldLabel(
                l('Gender', 'النوع'),
                optional: true,
                child: ChoiceRow<String>(
                  options: {'male': l('Male', 'ذكر'), 'female': l('Female', 'أنثى')},
                  value: _gender,
                  onChanged: (value) =>
                      setState(() => _gender = _gender == value ? null : value),
                ),
              ),
              FieldLabel(
                l('Blood type', 'فصيلة الدم'),
                optional: true,
                child: ChoiceRow<String>(
                  options: {for (final type in bloodTypes) type: type},
                  value: _bloodType,
                  onChanged: (value) =>
                      setState(() => _bloodType = _bloodType == value ? null : value),
                ),
              ),
              TagsField(
                key: _allergiesKey,
                label: l('Allergies', 'الحساسية'),
                hint: l('Penicillin', 'بنسلين'),
                values: _allergies,
                tone: Tone.danger,
                onChanged: (values) => setState(() => _allergies = values),
              ),
              TagsField(
                key: _chronicKey,
                label: l('Chronic conditions', 'أمراض مزمنة'),
                hint: l('Diabetes', 'سكر'),
                values: _chronic,
                onChanged: (values) => setState(() => _chronic = values),
              ),
              TagsField(
                key: _medicationsKey,
                label: l('Daily medicines', 'أدوية يومية'),
                hint: l('Metformin 500 mg', 'ميتفورمين 500 مجم'),
                values: _medications,
                onChanged: (values) => setState(() => _medications = values),
              ),
              AppField(
                label: l('National ID', 'الرقم القومي'),
                controller: _nationalId,
                kind: FieldKind.number,
                optional: true,
                maxLength: 14,
              ),
              AppField(
                label: l.notes,
                controller: _notes,
                kind: FieldKind.multiline,
                optional: true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
