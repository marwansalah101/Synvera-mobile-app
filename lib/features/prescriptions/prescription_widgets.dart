import 'package:file_picker/file_picker.dart';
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
import '../../widgets/page.dart';
import '../schedule/schedule_data.dart';
import 'prescription_pdf.dart';
import 'prescriptions_data.dart';

class PrescriptionTile extends ConsumerWidget {
  const PrescriptionTile(this.prescription, {this.showPatient = true, super.key});

  final Prescription prescription;
  final bool showPatient;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final p = prescription;
    return AppCard(
      padding: const EdgeInsets.all(14),
      onTap: () => showPrescription(context, p),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  showPatient ? p.patient.label(l) : p.diagnosis ?? l('Prescription', 'روشتة'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.titleSmall,
                ),
              ),
              const SizedBox(width: Gap.sm),
              if (p.sent)
                Pill(l('Sent', 'أُرسلت'), tone: Tone.success, icon: AppIcons.whatsappLogo)
              else
                Pill(l('Not sent', 'لم تُرسل')),
            ],
          ),
          Text(
            [
              l.dayIso(p.date),
              if (showPatient) ?p.diagnosis,
            ].join('  ·  '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodySmall!.tab,
          ),
          const SizedBox(height: 4),
          Text(
            [for (final m in p.medications) m.name].join(l(', ', '، ')),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.text.bodyMedium,
          ),
        ],
      ),
    );
  }
}

Future<void> showPrescription(BuildContext context, Prescription prescription) => showAppSheet(
      context,
      title: prescription.patient.label(context.l),
      subtitle: context.l.dayIso(prescription.date),
      builder: (_) => _PrescriptionSheet(prescription),
    );

class _PrescriptionSheet extends ConsumerStatefulWidget {
  const _PrescriptionSheet(this.prescription);

  final Prescription prescription;

  @override
  ConsumerState<_PrescriptionSheet> createState() => _PrescriptionSheetState();
}

class _PrescriptionSheetState extends ConsumerState<_PrescriptionSheet> with Submitting {
  Prescription get p => widget.prescription;

  PersonRef get _doctor {
    if (p.doctor.name != null || p.doctor.nameAr != null) return p.doctor;
    final doctor =
        ref.read(doctorsProvider).value?.where((item) => item.id == p.doctor.id).firstOrNull;
    return PersonRef(id: p.doctor.id, name: doctor?.name, nameAr: doctor?.nameAr);
  }

  Future<void> _send() async {
    final l = context.l;
    final messenger = ScaffoldMessenger.of(context);
    final sure = await confirm(
      context,
      title: l('Send on WhatsApp?', 'إرسال عبر واتساب؟'),
      message: l(
        '${p.patient.label(l)} receives this prescription as a PDF${p.patient.phone == null ? '' : ' on ${p.patient.phone}'}.',
        'سيستلم ${p.patient.label(l)} هذه الروشتة كملف PDF${p.patient.phone == null ? '' : ' على ${p.patient.phone}'}.',
      ),
      action: l('Send', 'إرسال'),
    );
    if (!sure || !mounted) return;
    SendResult? result;
    final ok = await submit(
      () async {
        final pdf = await buildPrescriptionPdf(p, viewer: ref.read(viewerProvider), doctor: _doctor);
        result = await ref.read(prescriptionsApiProvider).send(p.id, pdf);
      },
      changes: const [Topic.prescriptions],
    );
    if (!ok || !mounted) return;
    if (result == SendResult.sent) Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(content: Text(sendResultText(l, result!))));
  }

  Future<void> _savePdf() async {
    final l = context.l;
    final messenger = ScaffoldMessenger.of(context);
    final pdf = await buildPrescriptionPdf(p, viewer: ref.read(viewerProvider), doctor: _doctor);
    final saved = await FilePicker.saveFile(
      fileName: 'prescription-${p.date}.pdf',
      bytes: pdf,
      mimeType: 'application/pdf',
    );
    if (saved != null) {
      messenger.showSnackBar(SnackBar(content: Text(l('File saved', 'تم حفظ الملف'))));
    }
  }

  Future<void> _delete() async {
    final l = context.l;
    final sure = await confirm(
      context,
      title: l('Delete this prescription?', 'حذف هذه الروشتة؟'),
      message: l('It will be removed from the patient’s record for good.',
          'سيتم حذفها نهائيًا من ملف المريض.'),
      action: l('Delete', 'حذف'),
      danger: true,
    );
    if (!sure || !mounted) return;
    final ok = await submit(
      () => ref.read(prescriptionsApiProvider).delete(p.id),
      changes: const [Topic.prescriptions],
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final viewer = ref.watch(viewerProvider);
    final canSend = viewer.can(Permission.sendPrescriptions);
    final doctor = _doctor.label(l);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        submitNotice,
        if (doctor.isNotEmpty) DetailRow(l.doctor, doctor),
        if (p.diagnosis != null) DetailRow(l('Diagnosis', 'التشخيص'), p.diagnosis!, typed: true),
        if (p.sent && p.sentAt != null)
          DetailRow(l('Sent on WhatsApp', 'أُرسلت عبر واتساب'), l.moment(p.sentAt)),
        const SizedBox(height: Gap.sm),
        RowGroup(
          children: [
            for (final m in p.medications)
              LinkRow(
                typed: true,
                title: m.name,
                subtitle: [
                  if (m.instructions.isNotEmpty) m.instructions,
                  if (m.notes.isNotEmpty) m.notes,
                ].join('\n'),
              ),
          ],
        ),
        if (p.followup != null)
          Padding(
            padding: const EdgeInsets.only(top: Gap.md),
            child: Notice(p.followup!, icon: AppIcons.info, typed: true),
          ),
        const SizedBox(height: Gap.lg),
        if (canSend) ...[
          AppButton(
            p.sent ? l('Send again', 'إرسال مرة أخرى') : l('Send on WhatsApp', 'إرسال عبر واتساب'),
            icon: AppIcons.whatsappLogo,
            busy: busy,
            onPressed: _send,
          ),
          const SizedBox(height: Gap.sm),
        ],
        Wrap(
          spacing: Gap.sm,
          runSpacing: Gap.sm,
          children: [
            AppButton(
              l('Save PDF', 'حفظ PDF'),
              icon: AppIcons.filePdf,
              kind: ButtonKind.secondary,
              small: true,
              expand: false,
              onPressed: _savePdf,
            ),
            if (canSend) ...[
              AppButton(
                l.edit,
                icon: AppIcons.pencilSimple,
                kind: ButtonKind.secondary,
                small: true,
                expand: false,
                onPressed: () {
                  final router = GoRouter.of(context);
                  Navigator.of(context).pop();
                  router.push('/prescriptions/edit', extra: p);
                },
              ),
              AppButton(
                l.delete,
                icon: AppIcons.trash,
                kind: ButtonKind.secondary,
                small: true,
                expand: false,
                onPressed: busy ? null : _delete,
              ),
            ],
          ],
        ),
      ],
    );
  }
}

String sendResultText(L10n l, SendResult result) => switch (result) {
      SendResult.sent => l('Sent on WhatsApp', 'تم الإرسال عبر واتساب'),
      SendResult.noPhone => l('This patient has no phone number. Add one, then send again.',
          'لا يوجد رقم هاتف لهذا المريض. أضف الرقم ثم أعد الإرسال.'),
      SendResult.optedOut => l('This patient asked not to receive WhatsApp messages.',
          'طلب هذا المريض عدم استلام رسائل واتساب.'),
      SendResult.notConnected => l('The clinic’s WhatsApp is not connected. Connect it from Synvera on the web.',
          'واتساب العيادة غير متصل. قم بتوصيله من موقع سينفيرا.'),
      SendResult.notInPlan => l('WhatsApp sending is not part of the clinic’s plan.',
          'الإرسال عبر واتساب ليس ضمن باقة العيادة.'),
      SendResult.failed => l('WhatsApp did not accept the message. Try again in a minute.',
          'لم يتم إرسال الرسالة عبر واتساب. حاول مرة أخرى بعد دقيقة.'),
    };
