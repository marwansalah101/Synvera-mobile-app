import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/session/viewer.dart';
import '../../core/theme.dart';
import '../schedule/schedule_data.dart';
import 'prescriptions_data.dart';

const _width = 1240.0;
const _minHeight = 1754.0;
const _margin = 92.0;

/// Prescriptions are always in Arabic, as they are on the web.
const _ar = L10n(arabic: true);

/// The PDF a patient receives on WhatsApp.
///
/// The page is drawn as a picture first. PDF libraries do not join Arabic
/// letters, while Flutter's own text engine does.
Future<Uint8List> buildPrescriptionPdf(
  Prescription prescription, {
  required Viewer viewer,
  required PersonRef doctor,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final height = _Page(canvas).draw(prescription, viewer, doctor);
  final picture = recorder.endRecording();
  final image = await picture.toImage(_width.round(), height.round());
  final pixels = await image.toByteData();
  picture.dispose();

  final document = pw.Document(title: 'Prescription')
    ..addPage(
      pw.Page(
        // A long prescription makes the page taller instead of smaller.
        pageFormat: PdfPageFormat(
          PdfPageFormat.a4.width,
          PdfPageFormat.a4.width * height / _width,
        ),
        build: (_) => pw.FullPage(
          ignoreMargins: true,
          child: pw.Image(
            pw.RawImage(
              bytes: pixels!.buffer.asUint8List(),
              width: image.width,
              height: image.height,
            ),
            fit: pw.BoxFit.fill,
          ),
        ),
      ),
    );
  final bytes = await document.save();
  image.dispose();
  return bytes;
}

class _Page {
  _Page(this.canvas);

  final Canvas canvas;
  double y = 0;

  double draw(Prescription p, Viewer viewer, PersonRef doctor) {
    final clinic = _ar.name(viewer.clinicName, viewer.clinicNameAr);
    canvas.drawColor(const Color(0xFFFFFFFF), BlendMode.src);

    // The navy head, with the clinic on the right and the title on the left.
    canvas.drawRect(const Rect.fromLTWH(0, 0, _width, 220), _fill(AppColors.navy));
    _text(clinic.isEmpty ? 'العيادة' : clinic, 52, size: 42, weight: FontWeight.w700, color: _white, width: 700);
    _text(
      [viewer.clinicAddress, viewer.clinicPhone].nonNulls.join(' · '),
      122,
      size: 22,
      color: const Color(0xFFDCE6F4),
      width: 700,
      maxLines: 2,
    );
    _text('وصفة طبية', 80, size: 38, weight: FontWeight.w700, color: _white, left: true, width: 320);

    y = 262;
    _fact('التاريخ', _ar.dayIso(p.date));
    _fact('المريض', _ar.name(p.patient.name, p.patient.nameAr));
    final doctorName = doctor.label(_ar);
    if (doctorName.isNotEmpty) _fact('الطبيب', doctorName);

    _note('التشخيص', p.diagnosis);
    y += _text('الأدوية', y, size: 22, weight: FontWeight.w700, color: AppColors.navy) + 14;
    for (final (index, medication) in p.medications.indexed) {
      _medication(medication, shaded: index.isEven);
    }
    _note('تعليمات المتابعة', p.followup);

    final height = y + 110 < _minHeight ? _minHeight : y + 110;
    canvas.drawLine(
      Offset(_margin, height - 92),
      Offset(_width - _margin, height - 92),
      _stroke,
    );
    _text(
      'صادر من سينفيرا',
      height - 72,
      size: 18,
      weight: FontWeight.w600,
      color: AppColors.muted,
      center: true,
    );
    return height;
  }

  static const _white = Color(0xFFFFFFFF);
  static final _stroke = Paint()
    ..color = AppColors.border
    ..strokeWidth = 2
    ..style = PaintingStyle.stroke;

  static Paint _fill(Color color) => Paint()..color = color;

  void _fact(String label, String value) {
    y += _text(label, y, size: 18, weight: FontWeight.w700, color: AppColors.muted) + 2;
    y += _text(value, y, size: 28, weight: FontWeight.w600) + 10;
    canvas.drawLine(Offset(_margin, y), Offset(_width - _margin, y), _stroke);
    y += 16;
  }

  void _note(String label, String? value) {
    if (value == null || value.isEmpty) return;
    y += 10;
    final body = _layout(value, size: 26, weight: FontWeight.w500, inset: 24);
    final height = body.height + 66;
    _box(height, const Color(0xFFF8F9FA), outlined: false);
    _text(label, y + 14, size: 18, weight: FontWeight.w700, color: AppColors.muted, inset: 24);
    _paint(body, y + 46, inset: 24);
    y += height + 24;
  }

  void _medication(Medication medication, {required bool shaded}) {
    final detail = [
      if (medication.dose.isNotEmpty) 'الجرعة: ${medication.dose}',
      if (medication.frequency.isNotEmpty) 'التكرار: ${medication.frequency}',
      if (medication.duration.isNotEmpty) 'المدة: ${medication.duration}',
    ].join('  ·  ');
    final lines = [
      _layout(medication.name, size: 27, weight: FontWeight.w700, inset: 24),
      if (detail.isNotEmpty) _layout(detail, size: 22, color: const Color(0xFF495057), inset: 24),
      if (medication.notes.isNotEmpty)
        _layout('ملاحظات: ${medication.notes}', size: 20, color: AppColors.muted, inset: 24),
    ];
    final height = lines.fold<double>(36, (sum, line) => sum + line.height + 4);
    _box(height, shaded ? const Color(0xFFF8F9FA) : _white);
    var lineY = y + 18;
    for (final line in lines) {
      _paint(line, lineY, inset: 24);
      lineY += line.height + 4;
    }
    y += height + 14;
  }

  void _box(double height, Color color, {bool outlined = true}) {
    final shape = RRect.fromRectAndRadius(
      Rect.fromLTWH(_margin, y, _width - _margin * 2, height),
      const Radius.circular(14),
    );
    canvas.drawRRect(shape, _fill(color));
    if (outlined) canvas.drawRRect(shape, _stroke);
  }

  TextPainter _layout(
    String value, {
    required double size,
    FontWeight weight = FontWeight.w400,
    Color color = AppColors.ink,
    double inset = 0,
    double? width,
    int? maxLines,
    TextAlign align = TextAlign.start,
  }) =>
      TextPainter(
        text: TextSpan(
          text: value,
          style: TextStyle(
            fontFamily: 'NotoSansArabic',
            fontFamilyFallback: const ['DMSans'],
            fontSize: size,
            fontWeight: weight,
            color: color,
            height: 1.5,
          ),
        ),
        textDirection: TextDirection.rtl,
        textAlign: align,
        maxLines: maxLines,
        ellipsis: maxLines == null ? null : '…',
      )..layout(
          minWidth: width ?? _width - (_margin + inset) * 2,
          maxWidth: width ?? _width - (_margin + inset) * 2,
        );

  void _paint(TextPainter painter, double top, {double inset = 0, bool left = false}) {
    final x = left ? _margin : _width - _margin - inset - painter.width;
    painter
      ..paint(canvas, Offset(x, top))
      ..dispose();
  }

  /// Draws a line of text and returns its height.
  double _text(
    String value,
    double top, {
    required double size,
    FontWeight weight = FontWeight.w400,
    Color color = AppColors.ink,
    double inset = 0,
    double? width,
    int? maxLines,
    bool left = false,
    bool center = false,
  }) {
    if (value.isEmpty) return 0;
    final painter = _layout(
      value,
      size: size,
      weight: weight,
      color: color,
      inset: inset,
      width: width,
      maxLines: maxLines,
      align: left
          ? TextAlign.left
          : center
              ? TextAlign.center
              : TextAlign.start,
    );
    final height = painter.height;
    _paint(painter, top, inset: inset, left: left);
    return height;
  }
}
