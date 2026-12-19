import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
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
import 'patients_data.dart';

/// File types the server accepts, by extension.
const _contentTypes = {
  'pdf': 'application/pdf',
  'jpg': 'image/jpeg',
  'jpeg': 'image/jpeg',
  'png': 'image/png',
  'heic': 'image/heic',
  'webp': 'image/webp',
  'mp4': 'video/mp4',
  'mov': 'video/quicktime',
  'webm': 'video/webm',
  '3gp': 'video/3gpp',
};

String? contentTypeOf(String filename) {
  final dot = filename.lastIndexOf('.');
  return dot < 0 ? null : _contentTypes[filename.substring(dot + 1).toLowerCase()];
}

/// X-rays, lab results and photos on a patient's file.
class AttachmentsSection extends ConsumerWidget {
  const AttachmentsSection(this.patientId, this.attachments, {super.key});

  final String patientId;
  final List<Attachment> attachments;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final included = ref.watch(viewerProvider).has(PlanFeature.images);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (included)
          Padding(
            padding: const EdgeInsets.only(bottom: Gap.md),
            child: AppButton(
              l('Add a file', 'إضافة ملف'),
              icon: AppIcons.paperclip,
              kind: ButtonKind.secondary,
              onPressed: () => showAppSheet<void>(
                context,
                title: l('Add a file', 'إضافة ملف'),
                builder: (_) => _UploadForm(patientId),
              ),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.only(bottom: Gap.md),
            child: Notice(
              l('Adding files is not part of the clinic’s plan.',
                  'إضافة الملفات ليست ضمن باقة العيادة.'),
              icon: AppIcons.lockSimple,
            ),
          ),
        if (attachments.isEmpty)
          EmptyState(
            compact: true,
            icon: AppIcons.image,
            title: l('No files yet', 'لا توجد ملفات بعد'),
            message: l('X-rays, lab results and photos are kept here.',
                'تُحفظ هنا الأشعة والتحاليل والصور.'),
          )
        else
          RowGroup(
            children: [
              for (final file in attachments)
                LinkRow(
                  icon: file.isImage
                      ? AppIcons.image
                      : file.fileType.startsWith('video/')
                          ? AppIcons.videoCamera
                          : AppIcons.filePdf,
                  title: file.label ?? attachmentCategoryLabel(l, file.category),
                  subtitle: [
                    if (file.label != null) attachmentCategoryLabel(l, file.category),
                    l.moment(file.createdAt),
                    if (file.size > 0) l.fileSize(file.size),
                  ].join('  ·  '),
                  onTap: () => Navigator.of(context, rootNavigator: true).push(
                    MaterialPageRoute<void>(builder: (_) => AttachmentScreen(file)),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _UploadForm extends ConsumerStatefulWidget {
  const _UploadForm(this.patientId);

  final String patientId;

  @override
  ConsumerState<_UploadForm> createState() => _UploadFormState();
}

class _UploadFormState extends ConsumerState<_UploadForm> with Submitting {
  final _label = TextEditingController();
  String _category = 'lab_result';
  Uint8List? _bytes;
  String? _name;
  double _progress = 0;

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  Future<void> _photo() async {
    final photo = await ImagePicker().pickImage(
      source: ImageSource.camera,
      maxWidth: 2400,
      maxHeight: 2400,
      imageQuality: 88,
    );
    if (photo == null) return;
    final bytes = await photo.readAsBytes();
    _use(photo.name, bytes);
  }

  Future<void> _file() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: _contentTypes.keys.toList(),
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    _use(file.name, bytes);
  }

  void _use(String name, Uint8List bytes) {
    if (!mounted) return;
    if (contentTypeOf(name) == null) {
      showMessage(
        context,
        context.l('This file type is not supported. Use a PDF, photo or video.',
            'نوع الملف غير مدعوم. استخدم PDF أو صورة أو فيديو.'),
      );
      return;
    }
    setState(() {
      _name = name;
      _bytes = bytes;
    });
  }

  Future<void> _upload() async {
    final ok = await submit(
      () => ref.read(patientsApiProvider).uploadAttachment(
            patientId: widget.patientId,
            bytes: _bytes!,
            contentType: contentTypeOf(_name!)!,
            category: _category,
            label: _label.text.trim().isEmpty ? null : _label.text.trim(),
            onProgress: (value) {
              if (mounted) setState(() => _progress = value);
            },
          ),
      changes: const [Topic.patients],
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        submitNotice,
        Row(
          children: [
            Expanded(
              child: AppButton(
                l('Take a photo', 'التقاط صورة'),
                icon: AppIcons.camera,
                kind: ButtonKind.secondary,
                small: true,
                onPressed: busy ? null : _photo,
              ),
            ),
            const SizedBox(width: Gap.md),
            Expanded(
              child: AppButton(
                l('Choose a file', 'اختيار ملف'),
                icon: AppIcons.uploadSimple,
                kind: ButtonKind.secondary,
                small: true,
                onPressed: busy ? null : _file,
              ),
            ),
          ],
        ),
        if (_bytes != null)
          Padding(
            padding: const EdgeInsets.only(top: Gap.md),
            child: Notice('$_name  ·  ${l.fileSize(_bytes!.length)}', icon: AppIcons.paperclip),
          ),
        const SizedBox(height: Gap.lg),
        FieldLabel(
          l('What is it', 'نوع الملف'),
          child: ChoiceRow<String>(
            options: {
              for (final category in attachmentCategories)
                category: attachmentCategoryLabel(l, category),
            },
            value: _category,
            onChanged: (value) => setState(() => _category = value),
          ),
        ),
        AppField(
          label: l('Title', 'العنوان'),
          controller: _label,
          hint: l('Complete blood count', 'صورة دم كاملة'),
          optional: true,
          maxLength: 120,
          action: TextInputAction.done,
        ),
        if (busy)
          Padding(
            padding: const EdgeInsets.only(bottom: Gap.md),
            child: LinearProgressIndicator(
              value: _progress == 0 ? null : _progress,
              backgroundColor: AppColors.navyTint,
            ),
          ),
        AppButton(
          l('Upload', 'رفع الملف'),
          busy: busy,
          onPressed: _bytes == null ? null : _upload,
        ),
      ],
    );
  }
}

/// Shows a photo in the app. Other files are saved to the phone to open there.
class AttachmentScreen extends ConsumerWidget {
  const AttachmentScreen(this.attachment, {super.key});

  final Attachment attachment;

  String get _filename {
    final extension = _contentTypes.entries
        .where((entry) => entry.value == attachment.fileType)
        .map((entry) => entry.key)
        .firstOrNull;
    return 'synvera-${attachment.id.split('-').first}.${extension ?? 'bin'}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final provider = attachmentBytesProvider(attachment.id);
    final bytes = ref.watch(provider);
    return Scaffold(
      appBar: AppTopBar(
        title: attachment.label ?? attachmentCategoryLabel(l, attachment.category),
        subtitle: l.moment(attachment.createdAt),
        actions: [
          if (bytes.value != null && attachment.isImage)
            TopBarAction(
              icon: AppIcons.downloadSimple,
              tooltip: l('Save to phone', 'حفظ على الهاتف'),
              onPressed: () => _save(context, bytes.value!),
            ),
          TopBarAction(
            icon: AppIcons.trash,
            tooltip: l.delete,
            onPressed: () => _delete(context, ref),
          ),
        ],
      ),
      body: bytes.when(
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorState(error: error, onRetry: () => ref.invalidate(provider)),
        data: (data) => attachment.isImage
            ? ColoredBox(
                color: Colors.black,
                child: InteractiveViewer(
                  maxScale: 6,
                  child: Center(
                    child: Image.memory(
                      data,
                      semanticLabel: attachmentCategoryLabel(l, attachment.category),
                      errorBuilder: (_, _, _) => _SaveInstead(() => _save(context, data)),
                    ),
                  ),
                ),
              )
            : _SaveInstead(() => _save(context, data)),
      ),
    );
  }

  Future<void> _save(BuildContext context, Uint8List data) async {
    final l = context.l;
    final messenger = ScaffoldMessenger.of(context);
    final saved = await FilePicker.saveFile(
      fileName: _filename,
      bytes: data,
      mimeType: attachment.fileType,
    );
    if (saved != null) {
      messenger.showSnackBar(SnackBar(content: Text(l('File saved', 'تم حفظ الملف'))));
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l = context.l;
    final sure = await confirm(
      context,
      title: l('Delete this file?', 'حذف هذا الملف؟'),
      message: l('It will be removed from the patient’s record for good.',
          'سيتم حذفه نهائيًا من ملف المريض.'),
      action: l('Delete file', 'حذف الملف'),
      danger: true,
    );
    if (!sure || !context.mounted) return;
    final deleted = await runAction(
      context,
      ref,
      () => ref.read(patientsApiProvider).deleteAttachment(attachment.id),
      changes: const [Topic.patients],
    );
    if (deleted && context.mounted) Navigator.of(context).pop();
  }
}

class _SaveInstead extends StatelessWidget {
  const _SaveInstead(this.onSave);

  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: AppColors.background,
        child: Center(
          child: EmptyState(
            icon: AppIcons.fileText,
            title: context.l('Open this file on your phone', 'افتح هذا الملف على هاتفك'),
            message: context.l('Save it first, then open it from your files.',
                'احفظه أولًا ثم افتحه من ملفات الهاتف.'),
            action: context.l('Save to phone', 'حفظ على الهاتف'),
            onAction: onSave,
          ),
        ),
      );
}
