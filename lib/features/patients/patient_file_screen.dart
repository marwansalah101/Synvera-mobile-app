import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data.dart';
import '../../core/external.dart';
import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/icons.dart';
import '../../core/permissions.dart';
import '../../core/session/session.dart';
import '../../core/session/viewer.dart';
import '../../core/theme.dart';
import '../../widgets/basics.dart';
import '../../widgets/fields.dart';
import '../../widgets/page.dart';
import '../../widgets/patient_card.dart';
import '../../widgets/states.dart';
import '../billing/billing_widgets.dart';
import '../prescriptions/prescription_widgets.dart';
import '../schedule/booking_screens.dart';
import '../schedule/schedule_data.dart';
import 'attachments.dart';
import 'patients_data.dart';

enum _Section { summary, visits, bookings, prescriptions, invoices, files }

class PatientFileScreen extends ConsumerStatefulWidget {
  const PatientFileScreen(this.patientId, {super.key});

  final String patientId;

  @override
  ConsumerState<PatientFileScreen> createState() => _PatientFileScreenState();
}

class _PatientFileScreenState extends ConsumerState<PatientFileScreen> {
  _Section _section = _Section.summary;

  Future<void> _delete(Patient patient) async {
    final l = context.l;
    final sure = await confirm(
      context,
      title: l('Delete this patient?', 'حذف هذا المريض؟'),
      message: l(
        '${patient.label(l)} will disappear from every list in the clinic, with their visits and invoices.',
        'سيختفي ${patient.label(l)} من كل قوائم العيادة مع زياراته وفواتيره.',
      ),
      action: l('Delete patient', 'حذف المريض'),
      danger: true,
    );
    if (!sure || !mounted) return;
    final deleted = await runAction(
      context,
      ref,
      () => ref.read(patientsApiProvider).delete(patient.id),
      changes: const [Topic.patients],
      done: l('Patient deleted', 'تم حذف المريض'),
    );
    if (deleted && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final viewer = ref.watch(viewerProvider);
    final provider = patientFileProvider(widget.patientId);
    final value = ref.watch(provider);
    final patient = value.value?.patient;
    return AppPage(
      title: l('Patient file', 'ملف المريض'),
      onRefresh: () => ref.refresh(provider.future),
      actions: [
        if (patient != null && viewer.can(Permission.editPatients)) ...[
          TopBarAction(
            icon: AppIcons.pencilSimple,
            tooltip: l.edit,
            onPressed: () => context.push('/patient/${patient.id}/edit', extra: patient),
          ),
          TopBarAction(
            icon: AppIcons.trash,
            tooltip: l.delete,
            onPressed: () => _delete(patient),
          ),
        ],
      ],
      children: [
        AsyncView(
          value: value,
          onRetry: () => ref.invalidate(provider),
          builder: (file) => _content(file, viewer),
        ),
      ],
    );
  }

  Widget _content(PatientFile file, Viewer viewer) {
    final l = context.l;
    final patient = file.patient;
    final phone = patient.phone;
    final seesInvoices = viewer.can(Permission.viewBilling);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PatientCard(
          patient: patient,
          actions: [
            if (phone != null) ...[
              CardAction(
                icon: AppIcons.phone,
                label: l('Call', 'اتصال'),
                onTap: () => openExternal(context, phoneUri(phone)),
              ),
              CardAction(
                icon: AppIcons.whatsappLogo,
                label: l('WhatsApp', 'واتساب'),
                onTap: () => openExternal(context, whatsAppUri(phone)),
              ),
            ],
            if (viewer.can(Permission.bookAppointments))
              CardAction(
                icon: AppIcons.calendarPlus,
                label: l('Book', 'حجز'),
                onTap: () => context.push('/book', extra: _draft(patient)),
              ),
            if (viewer.isDoctor && viewer.can(Permission.sendPrescriptions))
              CardAction(
                icon: AppIcons.pill,
                label: l('Prescribe', 'روشتة'),
                onTap: () => context.push('/prescriptions/new', extra: _draft(patient)),
              )
            else if (viewer.can(Permission.logPayments))
              CardAction(
                icon: AppIcons.receipt,
                label: l('Invoice', 'فاتورة'),
                onTap: () => context.push('/invoices/new', extra: _draft(patient)),
              ),
          ],
        ),
        const SizedBox(height: Gap.lg),
        FilterBar<_Section>(
          options: {
            _Section.summary: l('Summary', 'ملخص'),
            _Section.visits: l('Visits', 'الزيارات'),
            _Section.bookings: l('Bookings', 'المواعيد'),
            _Section.prescriptions: l('Prescriptions', 'الروشتات'),
            if (seesInvoices) _Section.invoices: l('Invoices', 'الفواتير'),
            _Section.files: l('Files', 'الملفات'),
          },
          counts: {
            _Section.visits: file.visits.length,
            _Section.bookings: file.appointments.length,
            _Section.prescriptions: file.prescriptions.length,
            _Section.invoices: file.invoices.length,
            _Section.files: file.attachments.length,
          },
          value: _section,
          onChanged: (section) => setState(() => _section = section),
        ),
        const SizedBox(height: Gap.lg),
        switch (_section) {
          _Section.summary => _Summary(file, showBalance: seesInvoices),
          _Section.visits => _Visits(file),
          _Section.bookings => _Bookings(file),
          _Section.prescriptions => file.prescriptions.isEmpty
              ? EmptyState(
                  compact: true,
                  icon: AppIcons.pill,
                  title: l('No prescriptions yet', 'لا توجد روشتات بعد'),
                )
              : Column(
                  children: [
                    for (final item in file.prescriptions)
                      _Spaced(PrescriptionTile(item, showPatient: false)),
                  ],
                ),
          _Section.invoices => file.invoices.isEmpty
              ? EmptyState(
                  compact: true,
                  icon: AppIcons.receipt,
                  title: l('No invoices yet', 'لا توجد فواتير بعد'),
                )
              : Column(
                  children: [
                    for (final invoice in file.invoices)
                      _Spaced(InvoiceTile(invoice, showPatient: false)),
                  ],
                ),
          _Section.files => AttachmentsSection(patient.id, file.attachments),
        },
      ],
    );
  }

  BookingDraft _draft(Patient patient) =>
      BookingDraft(patientId: patient.id, patientName: patient.label(context.l));
}

class _Spaced extends StatelessWidget {
  const _Spaced(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.only(bottom: Gap.md), child: child);
}

class _Summary extends ConsumerWidget {
  const _Summary(this.file, {required this.showBalance});

  final PatientFile file;
  final bool showBalance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final patient = file.patient;
    final last = file.visits.firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showBalance && patient.balance > 0)
          _Spaced(Notice(
            l('Owes ${l.money(patient.balance)}', 'عليه ${l.money(patient.balance)}'),
            tone: Tone.warning,
            icon: AppIcons.coins,
          )),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (patient.phone != null) DetailRow(l.phone, patient.phone!, ltr: true),
              if (patient.nationalId != null)
                DetailRow(l('National ID', 'الرقم القومي'), patient.nationalId!, ltr: true),
              DetailRow(
                l('Daily medicines', 'أدوية يومية'),
                patient.medications.isEmpty
                    ? l('None recorded', 'لا يوجد')
                    : patient.medications.join(l(', ', '، ')),
              ),
              DetailRow(
                l('Consent form', 'إقرار الموافقة'),
                patient.consentSigned ? l('Signed', 'موقّع') : l('Not signed', 'غير موقّع'),
              ),
              if (patient.notes != null) ...[
                const Divider(height: Gap.xl),
                Text(l.notes, style: context.text.labelMedium),
                const SizedBox(height: 4),
                TypedText(patient.notes!, style: context.text.bodyMedium),
              ],
            ],
          ),
        ),
        if (!patient.consentSigned)
          Padding(
            padding: const EdgeInsets.only(top: Gap.md),
            child: AppButton(
              l('Record signed consent', 'تسجيل توقيع الإقرار'),
              icon: AppIcons.check,
              kind: ButtonKind.secondary,
              onPressed: () async {
                final sure = await confirm(
                  context,
                  title: l('Has the patient signed?', 'هل وقّع المريض؟'),
                  message: l('This records today’s date and your name on the consent.',
                      'سيتم تسجيل تاريخ اليوم واسمك على الإقرار.'),
                  action: l('Yes, signed', 'نعم، وقّع'),
                );
                if (sure && context.mounted) {
                  await runAction(
                    context,
                    ref,
                    () => ref.read(patientsApiProvider).signConsent(patient.id),
                    changes: const [Topic.patients],
                  );
                }
              },
            ),
          ),
        if (last != null) ...[
          SectionHeader(l('Last visit', 'آخر زيارة')),
          VisitTile(last, file),
        ],
      ],
    );
  }
}

class _Visits extends StatelessWidget {
  const _Visits(this.file);

  final PatientFile file;

  @override
  Widget build(BuildContext context) => file.visits.isEmpty
      ? EmptyState(
          compact: true,
          icon: AppIcons.stethoscope,
          title: context.l('No visits yet', 'لا توجد زيارات بعد'),
        )
      : Column(
          children: [for (final visit in file.visits) _Spaced(VisitTile(visit, file))],
        );
}

class VisitTile extends ConsumerWidget {
  const VisitTile(this.visit, this.file, {super.key});

  final VisitRecord visit;
  final PatientFile file;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final done = file.proceduresIn(visit.id);
    final doctor = ref.watch(doctorNameProvider(visit.doctorId))?.label(l);
    return AppCard(
      padding: const EdgeInsets.all(14),
      onTap: () => context.push('/visit/${visit.id}/summary?patientId=${file.patient.id}'),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  [l.dayIso(visit.date), ?doctor].join('  ·  '),
                  style: context.text.labelMedium!.tab,
                ),
                const SizedBox(height: 2),
                if (visit.diagnosis case final diagnosis?)
                  TypedText(diagnosis, style: context.text.titleSmall)
                else
                  Text(
                    l('No diagnosis recorded', 'لم يُسجل تشخيص'),
                    style: context.text.titleSmall!.tint(AppColors.muted),
                  ),
                if (visit.complaint != null)
                  TypedText(visit.complaint!, maxLines: 2, style: context.text.bodySmall),
                if (done.isNotEmpty)
                  Text(
                    done.join(l(', ', '، ')),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodySmall!.tint(AppColors.navy),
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

class _Bookings extends ConsumerWidget {
  const _Bookings(this.file);

  final PatientFile file;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    if (file.appointments.isEmpty) {
      return EmptyState(
        compact: true,
        icon: AppIcons.calendarBlank,
        title: l('No bookings yet', 'لا توجد مواعيد بعد'),
      );
    }
    return RowGroup(
      children: [
        for (final a in file.appointments)
          LinkRow(
            title: '${l.dayShortIso(a.date)}${l(', ', '، ')}${l.clock(a.time)}',
            subtitle: [
              ?ref.watch(doctorNameProvider(a.doctor.id))?.label(l),
              ?a.reason,
            ].join('  ·  '),
            trailing: Pill(a.status.label(l), tone: a.status.tone),
          ),
      ],
    );
  }
}

/// Looks up a doctor for records that carry only their id.
final doctorNameProvider = Provider.autoDispose.family<Doctor?, String?>((ref, id) =>
    ref.watch(doctorsProvider).value?.where((doctor) => doctor.id == id).firstOrNull);
