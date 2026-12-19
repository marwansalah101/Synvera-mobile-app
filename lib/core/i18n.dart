import 'package:flutter/widgets.dart';

/// English and Arabic copy, written side by side where it is used:
/// `context.l('Save', 'حفظ')`. A missing translation is a compile error.
class L10n {
  const L10n({required this.arabic});

  final bool arabic;

  String call(String en, String ar) => arabic ? ar : en;

  /// Picks the name for the current language, falling back to the other one.
  String name(String? en, String? ar) {
    final first = arabic ? ar : en;
    final second = arabic ? en : ar;
    return first ?? second ?? '';
  }

  // Words that repeat across screens.
  String get save => this('Save', 'حفظ');
  String get cancel => this('Cancel', 'إلغاء');
  String get close => this('Close', 'إغلاق');
  String get delete => this('Delete', 'حذف');
  String get edit => this('Edit', 'تعديل');
  String get add => this('Add', 'إضافة');
  String get retry => this('Try again', 'حاول مرة أخرى');
  String get all => this('All', 'الكل');
  String get optional => this('optional', 'اختياري');
  String get patient => this('Patient', 'المريض');
  String get doctor => this('Doctor', 'الطبيب');
  String get date => this('Date', 'التاريخ');
  String get time => this('Time', 'الوقت');
  String get reason => this('Reason', 'السبب');
  String get notes => this('Notes', 'ملاحظات');
  String get amount => this('Amount', 'المبلغ');
  String get phone => this('Phone', 'الهاتف');
  String get quantity => this('Quantity', 'الكمية');
  String get today => this('Today', 'اليوم');
  String get tomorrow => this('Tomorrow', 'غدًا');
  String get yesterday => this('Yesterday', 'أمس');
}

extension L10nContext on BuildContext {
  L10n get l => L10n(arabic: Localizations.localeOf(this).languageCode == 'ar');
}

final _firstLetter = RegExp(r'[A-Za-z\u00C0-\u024F\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFF]');

/// The direction of text someone typed, from its first letter, or null when
/// it has no letters. Doctors often write English notes in the Arabic app.
TextDirection? typedDirection(String text) {
  final letter = _firstLetter.firstMatch(text)?[0];
  if (letter == null) return null;
  return letter.codeUnitAt(0) < 0x0590 ? TextDirection.ltr : TextDirection.rtl;
}

/// Turns start and end into left and right for the screen's direction, so
/// text in the other direction still lines up with the screen.
TextAlign screenAlign(BuildContext context, TextAlign align) {
  final rtl = Directionality.of(context) == TextDirection.rtl;
  return switch (align) {
    TextAlign.start => rtl ? TextAlign.right : TextAlign.left,
    TextAlign.end => rtl ? TextAlign.left : TextAlign.right,
    _ => align,
  };
}
