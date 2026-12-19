import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../core/i18n.dart';
import '../core/icons.dart';
import '../core/theme.dart';
import 'basics.dart';

/// A label above any input.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.label, {required this.child, this.optional = false, super.key});

  final String label;
  final Widget child;
  final bool optional;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Gap.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text.rich(
                TextSpan(
                  text: label,
                  children: [
                    if (optional)
                      TextSpan(
                        text: ' (${context.l.optional})',
                        style: context.text.labelMedium!.copyWith(fontSize: 13),
                      ),
                  ],
                ),
                style: context.text.titleSmall,
              ),
            ),
            child,
          ],
        ),
      );
}

/// `reading` is for measurements such as 120/80 or 37.5.
enum FieldKind { text, multiline, number, decimal, phone, email, password, code, reading }

class AppField extends StatefulWidget {
  const AppField({
    required this.label,
    required this.controller,
    this.kind = FieldKind.text,
    this.hint,
    this.suffix,
    this.optional = false,
    this.showOptional = true,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.action = TextInputAction.next,
    this.autofillHints,
    this.maxLength,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final FieldKind kind;
  final String? hint;
  final String? suffix;
  final bool optional;

  /// Off on forms where nothing is required, so the label is not repeated.
  final bool showOptional;

  /// Called with trimmed, non-empty text.
  final String? Function(String value)? validator;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onSubmitted;
  final TextInputAction action;
  final List<String>? autofillHints;
  final int? maxLength;

  @override
  State<AppField> createState() => _AppFieldState();
}

class _AppFieldState extends State<AppField> {
  bool _hidden = true;

  /// Free text follows the direction of what is typed, so an English note in
  /// the Arabic app keeps its full stop at the end.
  late TextDirection? _typed = typedDirection(widget.controller.text);

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_followText);
  }

  @override
  void didUpdateWidget(AppField old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_followText);
      widget.controller.addListener(_followText);
      _followText();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_followText);
    super.dispose();
  }

  void _followText() {
    final next = typedDirection(widget.controller.text);
    if (next != _typed) setState(() => _typed = next);
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    final password = kind == FieldKind.password;
    final leftToRight = kind != FieldKind.text && kind != FieldKind.multiline;
    final l = context.l;
    return FieldLabel(
      widget.label,
      optional: widget.optional && widget.showOptional,
      child: TextFormField(
        controller: widget.controller,
        obscureText: password && _hidden,
        autocorrect: !password && kind != FieldKind.email,
        enableSuggestions: !password,
        keyboardType: switch (kind) {
          FieldKind.number || FieldKind.code => TextInputType.number,
          FieldKind.decimal => const TextInputType.numberWithOptions(decimal: true),
          FieldKind.phone => TextInputType.phone,
          FieldKind.email => TextInputType.emailAddress,
          FieldKind.multiline => TextInputType.multiline,
          FieldKind.reading => TextInputType.datetime,
          _ => TextInputType.text,
        },
        textInputAction: kind == FieldKind.multiline ? TextInputAction.newline : widget.action,
        minLines: kind == FieldKind.multiline ? 3 : 1,
        maxLines: kind == FieldKind.multiline ? 8 : 1,
        textDirection: leftToRight ? TextDirection.ltr : _typed,
        textAlign: screenAlign(context, TextAlign.start),
        style: context.text.bodyLarge!.copyWith(fontFeatures: leftToRight ? tabular : null),
        autofillHints: widget.autofillHints,
        inputFormatters: [
          if (leftToRight && !password) const WesternDigits(),
          if (kind == FieldKind.number || kind == FieldKind.code || kind == FieldKind.phone)
            FilteringTextInputFormatter.digitsOnly,
          if (kind == FieldKind.decimal)
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
          if (widget.maxLength != null) LengthLimitingTextInputFormatter(widget.maxLength),
        ],
        decoration: InputDecoration(
          hintText: widget.hint,
          suffixText: widget.suffix,
          suffixStyle: context.text.bodyMedium!.tint(AppColors.muted),
          suffixIcon: password
              ? IconButton(
                  tooltip: _hidden
                      ? l('Show password', 'إظهار كلمة المرور')
                      : l('Hide password', 'إخفاء كلمة المرور'),
                  icon: Icon(_hidden ? AppIcons.eye : AppIcons.eyeSlash, size: 20),
                  onPressed: () => setState(() => _hidden = !_hidden),
                )
              : null,
        ),
        autovalidateMode: AutovalidateMode.onUnfocus,
        validator: (value) {
          final text = (value ?? '').trim();
          if (text.isEmpty) {
            return widget.optional ? null : l('This field is required', 'هذا الحقل مطلوب');
          }
          return widget.validator?.call(text);
        },
        onChanged: widget.onChanged,
        onFieldSubmitted: widget.onSubmitted == null ? null : (_) => widget.onSubmitted!(),
      ),
    );
  }
}

/// Turns digits typed on an Arabic keyboard into the Western ones the API
/// expects.
class WesternDigits extends TextInputFormatter {
  const WesternDigits();

  static String convert(String text) => text.replaceAllMapped(
        RegExp('[\u0660-\u0669\u06F0-\u06F9\u066B]'),
        (m) {
          final code = m[0]!.codeUnitAt(0);
          if (code == 0x066B) return '.';
          return '${code - (code >= 0x06F0 ? 0x06F0 : 0x0660)}';
        },
      );

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      newValue.copyWith(text: convert(newValue.text));
}

class SearchField extends StatelessWidget {
  const SearchField({required this.hint, required this.onChanged, this.controller, super.key});

  final String hint;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: const Icon(AppIcons.magnifyingGlass, size: 20, color: AppColors.muted),
        ),
      );
}

/// A field that opens a picker instead of the keyboard.
class PickerField extends StatelessWidget {
  const PickerField({
    required this.label,
    required this.value,
    required this.onTap,
    this.placeholder,
    this.icon = AppIcons.caretDown,
    this.optional = false,
    this.error,
    super.key,
  });

  final String label;
  final String? value;
  final String? placeholder;
  final VoidCallback? onTap;
  final IconData icon;
  final bool optional;
  final String? error;

  @override
  Widget build(BuildContext context) => FieldLabel(
        label,
        optional: optional,
        child: Semantics(
          button: true,
          child: InkWell(
            onTap: onTap,
            borderRadius: const BorderRadius.all(Radii.md),
            child: InputDecorator(
              decoration: InputDecoration(
                errorText: error,
                suffixIcon: Icon(icon, size: 18, color: AppColors.muted),
                enabled: onTap != null,
              ),
              child: Text(
                value ?? placeholder ?? context.l('Choose', 'اختر'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.bodyLarge!
                    .tint(value == null ? AppColors.muted : AppColors.ink),
              ),
            ),
          ),
        ),
      );
}

Future<DateTime?> pickDay(
  BuildContext context, {
  DateTime? initial,
  DateTime? first,
  DateTime? last,
}) async {
  final today = dateOnly(cairoNow());
  final from = first ?? DateTime.utc(today.year - 3);
  final to = last ?? DateTime.utc(today.year + 2, 12, 31);
  var start = initial ?? today;
  if (start.isBefore(from)) start = from;
  if (start.isAfter(to)) start = to;
  final picked = await showDatePicker(
    context: context,
    initialDate: start,
    firstDate: from,
    lastDate: to,
  );
  return picked == null ? null : dateOnly(picked);
}

class DateField extends StatelessWidget {
  const DateField({
    required this.label,
    required this.value,
    required this.onChanged,
    this.first,
    this.last,
    this.optional = false,
    super.key,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  final DateTime? first;
  final DateTime? last;
  final bool optional;

  @override
  Widget build(BuildContext context) => PickerField(
        label: label,
        value: value == null ? null : '${context.l.weekday(value!)} ${context.l.day(value!)}',
        icon: AppIcons.calendarBlank,
        optional: optional,
        onTap: () async {
          final day = await pickDay(context, initial: value, first: first, last: last);
          if (day != null) onChanged(day);
        },
      );
}

/// A choice between a few options, all visible.
class ChoiceRow<T> extends StatelessWidget {
  const ChoiceRow({required this.options, required this.value, required this.onChanged, super.key});

  final Map<T, String> options;
  final T? value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: Gap.sm,
        runSpacing: Gap.sm,
        children: [
          for (final entry in options.entries)
            ChoicePill(
              label: entry.value,
              selected: entry.key == value,
              onTap: () => onChanged(entry.key),
            ),
        ],
      );
}

class ChoicePill extends StatelessWidget {
  const ChoicePill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.enabled = true,
    this.count,
    super.key,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final int? count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = !enabled
        ? const Color(0xFFA9B4C0)
        : selected
            ? Colors.white
            : AppColors.ink;
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      child: Material(
        color: selected
            ? AppColors.navy
            : enabled
                ? AppColors.surface
                : const Color(0xFFF1F4F7),
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radii.md),
          side: BorderSide(color: selected ? AppColors.navy : AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40, minWidth: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: context.text.titleSmall!.medium.tab.copyWith(
                        color: color,
                        decoration: enabled ? null : TextDecoration.lineThrough,
                      ),
                    ),
                  ),
                  if (count != null) ...[
                    const SizedBox(width: 6),
                    Text(
                      '$count',
                      style: context.text.labelMedium!.tab
                          .tint(selected ? const Color(0xCCFFFFFF) : AppColors.muted),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Filters that scroll sideways when they do not fit.
class FilterBar<T> extends StatelessWidget {
  const FilterBar({
    required this.options,
    required this.value,
    required this.onChanged,
    this.counts = const {},
    super.key,
  });

  final Map<T, String> options;
  final Map<T, int> counts;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: Row(
          children: [
            for (final entry in options.entries)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: Gap.sm),
                child: ChoicePill(
                  label: entry.value,
                  count: counts[entry.key],
                  selected: entry.key == value,
                  onTap: () => onChanged(entry.key),
                ),
              ),
          ],
        ),
      );
}

class SwitchRow extends StatelessWidget {
  const SwitchRow({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    super.key,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: InkWell(
          onTap: onChanged == null ? null : () => onChanged!(!value),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: Gap.sm),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: context.text.titleSmall),
                      if (subtitle != null) Text(subtitle!, style: context.text.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(width: Gap.md),
                Switch(value: value, onChanged: onChanged),
              ],
            ),
          ),
        ),
      );
}

/// A list of short entries, such as allergies, added one at a time.
class TagsField extends StatefulWidget {
  const TagsField({
    required this.label,
    required this.values,
    required this.onChanged,
    this.hint,
    this.tone = Tone.navy,
    super.key,
  });

  final String label;
  final List<String> values;
  final ValueChanged<List<String>> onChanged;
  final String? hint;
  final Tone tone;

  @override
  State<TagsField> createState() => TagsFieldState();
}

class TagsFieldState extends State<TagsField> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  /// Keeps text that was typed but not added, so saving never drops it.
  List<String> commit() {
    final added = [
      for (final part in _input.text.split(RegExp('[,،\n]')))
        if (part.trim().isNotEmpty) part.trim(),
    ];
    _input.clear();
    if (added.isEmpty) return widget.values;
    final next = {...widget.values, ...added}.toList();
    widget.onChanged(next);
    return next;
  }

  @override
  Widget build(BuildContext context) {
    final (color, background) = toneColors(widget.tone);
    return FieldLabel(
      widget.label,
      optional: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.values.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: Gap.sm),
              child: Wrap(
                spacing: Gap.sm,
                runSpacing: Gap.sm,
                children: [
                  for (final value in widget.values)
                    InputChip(
                      label: Text(value, style: context.text.titleSmall!.tint(color)),
                      backgroundColor: background,
                      side: BorderSide.none,
                      deleteIcon: Icon(AppIcons.x, size: 14, color: color),
                      deleteButtonTooltipMessage: context.l('Remove $value', 'إزالة $value'),
                      onDeleted: () =>
                          widget.onChanged([...widget.values]..remove(value)),
                    ),
                ],
              ),
            ),
          TextField(
            controller: _input,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => commit(),
            // Keeps the keyboard up so the next entry can be typed at once.
            onEditingComplete: () {},
            decoration: InputDecoration(
              hintText: widget.hint,
              suffixIcon: IconButton(
                tooltip: context.l.add,
                onPressed: commit,
                icon: const Icon(AppIcons.plus, size: 18),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Plus and minus around a whole number.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    required this.value,
    required this.onChanged,
    this.min = 1,
    this.max = 999,
    super.key,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          RoundIconButton(
            icon: AppIcons.minus,
            tooltip: context.l('Less', 'أقل'),
            onPressed: value <= min ? null : () => onChanged(value - 1),
          ),
          SizedBox(
            width: 44,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: context.text.titleMedium!.tab,
            ),
          ),
          RoundIconButton(
            icon: AppIcons.plus,
            tooltip: context.l('More', 'أكثر'),
            onPressed: value >= max ? null : () => onChanged(value + 1),
          ),
        ],
      );
}
