import 'package:material_ui/material_ui.dart';

import '../core/i18n.dart';
import '../core/icons.dart';
import '../core/theme.dart';

/// The white surface most content sits on.
class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(Gap.lg),
    this.color = AppColors.surface,
    this.borderColor = AppColors.border,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radii.lg);
    return DecoratedBox(
      decoration: const BoxDecoration(borderRadius: radius, boxShadow: Shadows.card),
      child: Material(
        color: color,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: borderColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

enum ButtonKind { primary, secondary, ghost, danger }

class AppButton extends StatelessWidget {
  const AppButton(
    this.label, {
    required this.onPressed,
    this.kind = ButtonKind.primary,
    this.icon,
    this.busy = false,
    this.expand = true,
    this.small = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final ButtonKind kind;
  final IconData? icon;

  /// Shows a spinner and ignores taps while work is running.
  final bool busy;
  final bool expand;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final (background, foreground, side) = switch (kind) {
      ButtonKind.primary => (AppColors.navy, Colors.white, BorderSide.none),
      ButtonKind.secondary => (
          AppColors.surface,
          AppColors.navy,
          const BorderSide(color: AppColors.border),
        ),
      ButtonKind.ghost => (Colors.transparent, AppColors.navy, BorderSide.none),
      ButtonKind.danger => (AppColors.danger, Colors.white, BorderSide.none),
    };
    return FilledButton(
      onPressed: busy ? () {} : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        disabledBackgroundColor:
            kind == ButtonKind.ghost ? Colors.transparent : const Color(0xFFE3E8ED),
        disabledForegroundColor: AppColors.muted,
        elevation: 0,
        side: onPressed == null ? BorderSide.none : side,
        minimumSize: Size(expand ? double.infinity : 0, small ? minTouch : 50),
        padding: EdgeInsets.symmetric(horizontal: small ? 14 : 18, vertical: 6),
        textStyle: small ? context.text.titleSmall : context.text.labelLarge,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radii.md)),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: busy
          ? SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2.4, color: foreground),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: small ? 18 : 20),
                  const SizedBox(width: Gap.sm),
                ],
                Flexible(child: Text(label, textAlign: TextAlign.center)),
              ],
            ),
    );
  }
}

class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color = AppColors.navy,
    this.background = AppColors.navyTint,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => IconButton(
        onPressed: onPressed,
        tooltip: tooltip,
        icon: Icon(icon, size: 20),
        style: IconButton.styleFrom(
          foregroundColor: color,
          backgroundColor: background,
          disabledBackgroundColor: const Color(0xFFF0F3F6),
          minimumSize: const Size.square(minTouch),
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radii.md)),
        ),
      );
}

/// The floating button that adds to the list on screen.
class AddButton extends StatelessWidget {
  const AddButton(this.label, {required this.onPressed, this.icon = AppIcons.plus, super.key});

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FloatingActionButton.extended(
        // Several tabs keep one alive at the same time.
        heroTag: null,
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        elevation: 3,
        onPressed: onPressed,
        icon: Icon(icon, size: 20),
        label: Text(label, style: context.text.labelLarge!.white),
      );
}

enum Tone { neutral, navy, success, warning, danger, info }

(Color, Color) toneColors(Tone tone) => switch (tone) {
      Tone.neutral => (AppColors.muted, const Color(0xFFEFF2F5)),
      Tone.navy => (AppColors.navy, AppColors.navyTint),
      Tone.success => (AppColors.success, AppColors.successTint),
      Tone.warning => (AppColors.warning, AppColors.warningTint),
      Tone.danger => (AppColors.danger, AppColors.dangerTint),
      Tone.info => (AppColors.info, AppColors.infoTint),
    };

/// A short status label.
class Pill extends StatelessWidget {
  const Pill(this.label, {this.tone = Tone.neutral, this.icon, super.key});

  final String label;
  final Tone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (color, background) = toneColors(tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: const BorderRadius.all(Radii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 13, color: color), const SizedBox(width: 4)],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.labelMedium!.semibold.tint(color),
            ),
          ),
        ],
      ),
    );
  }
}

/// Initials on a quiet tint. Patients have no photos in Synvera.
class Avatar extends StatelessWidget {
  const Avatar(this.name, {this.size = 42, this.onDark = false, super.key});

  final String name;
  final double size;
  final bool onDark;

  static String initials(String name) {
    final words = name
        .replaceFirst(RegExp(r'^(Dr\.?|د\.?)\s+', caseSensitive: false), '')
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    if (words.isEmpty) return '';
    final first = words.first.characters.first;
    if (words.length == 1) return first.toUpperCase();
    final last = words.last.characters.first;
    // Two Arabic letters side by side would join into a word.
    final arabic = RegExp(r'[\u0600-\u06FF]').hasMatch(first);
    return arabic ? '$first\u200C$last' : (first + last).toUpperCase();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: onDark ? const Color(0x26FFFFFF) : AppColors.navyTint,
            shape: BoxShape.circle,
          ),
          child: Text(
            initials(name),
            textScaler: TextScaler.noScaling,
            style: context.text.titleSmall!.copyWith(
              fontSize: size * 0.34,
              height: 1.2,
              color: onDark ? Colors.white : AppColors.navy,
            ),
          ),
        ),
      );
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {this.action, this.onAction, this.count, super.key});

  final String title;
  final String? action;
  final VoidCallback? onAction;
  final int? count;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: Gap.xl, bottom: Gap.sm),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 32),
          child: Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: title,
                    children: [
                      if (count != null)
                        TextSpan(
                          text: '  $count',
                          style: context.text.titleMedium!.tab.tint(AppColors.muted),
                        ),
                    ],
                  ),
                  style: context.text.titleMedium!.tint(AppColors.title),
                ),
              ),
              if (action != null)
                TextButton(
                  onPressed: onAction,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.accent,
                    padding: const EdgeInsets.symmetric(horizontal: Gap.sm),
                    minimumSize: const Size(minTouch, 36),
                  ),
                  child: Text(action!, style: context.text.titleSmall!.tint(AppColors.accent)),
                ),
            ],
          ),
        ),
      );
}

/// One figure with its label.
class StatTile extends StatelessWidget {
  const StatTile({
    required this.label,
    required this.value,
    this.icon,
    this.note,
    this.tone = Tone.navy,
    this.noteTone = Tone.neutral,
    this.onTap,
    super.key,
  });

  final String label;
  final String value;
  final IconData? icon;
  final String? note;
  final Tone tone;
  final Tone noteTone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (color, background) = toneColors(tone);
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: const BorderRadius.all(Radii.sm),
                  ),
                  child: Icon(icon, size: 16, color: color),
                ),
                const SizedBox(width: Gap.sm),
              ],
              Expanded(
                child: Text(
                  label,
                  style: context.text.labelMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.sm),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(value, style: context.text.headlineSmall!.tab),
          ),
          if (note != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                note!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.labelMedium!.tint(toneColors(noteTone).$1),
              ),
            ),
        ],
      ),
    );
  }
}

/// Equal-height tiles, two per row.
class TileGrid extends StatelessWidget {
  const TileGrid({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (var i = 0; i < children.length; i += 2)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : Gap.md),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: children[i]),
                    if (i + 1 < children.length) ...[
                      const SizedBox(width: Gap.md),
                      Expanded(child: children[i + 1]),
                    ],
                  ],
                ),
              ),
            ),
        ],
      );
}

/// A label on one side and its value on the other.
/// Text someone typed. It reads in its own direction, so an English note in
/// the Arabic app keeps its full stop at the end, but lines up with the screen
/// like the text around it.
class TypedText extends StatelessWidget {
  const TypedText(this.text, {this.style, this.maxLines, this.align = TextAlign.start, super.key});

  final String text;
  final TextStyle? style;
  final int? maxLines;

  /// [TextAlign.start] and [TextAlign.end] follow the screen, not the text.
  final TextAlign align;

  @override
  Widget build(BuildContext context) => Text(
        text,
        textDirection: typedDirection(text),
        textAlign: screenAlign(context, align),
        maxLines: maxLines,
        overflow: maxLines == null ? null : TextOverflow.ellipsis,
        style: style,
      );
}

class DetailRow extends StatelessWidget {
  const DetailRow(
    this.label,
    this.value, {
    this.strong = false,
    this.color,
    this.ltr = false,
    this.typed = false,
    super.key,
  });

  final String label;
  final String value;
  final bool strong;
  final Color? color;

  /// For phone numbers and codes, which read left to right in both languages.
  final bool ltr;

  /// For text someone typed, which reads in its own direction.
  final bool typed;

  @override
  Widget build(BuildContext context) {
    final style = (strong ? context.text.titleMedium! : context.text.bodyMedium!.medium).tab;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: context.text.bodyMedium!.tint(AppColors.muted)),
          const SizedBox(width: Gap.lg),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                value,
                textAlign: screenAlign(context, TextAlign.end),
                textDirection: ltr ? TextDirection.ltr : (typed ? typedDirection(value) : null),
                style: color == null ? style : style.tint(color!),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A row inside a card that leads somewhere.
class LinkRow extends StatelessWidget {
  const LinkRow({
    required this.title,
    this.subtitle,
    this.icon,
    this.leading,
    this.trailing,
    this.onTap,
    this.locked = false,
    this.danger = false,
    this.typed = false,
    super.key,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool locked;
  final bool danger;

  /// The title and subtitle are text someone typed; see [TypedText].
  final bool typed;

  @override
  Widget build(BuildContext context) {
    final color = danger ? AppColors.danger : AppColors.navy;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: 10),
          child: Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: Gap.md)],
              if (icon != null) ...[
                Icon(icon, size: 22, color: locked ? AppColors.muted : color),
                const SizedBox(width: Gap.md),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (typed)
                      TypedText(title, style: context.text.titleSmall)
                    else
                      Text(
                        title,
                        style: context.text.titleSmall!.tint(danger ? color : AppColors.ink),
                      ),
                    if (subtitle != null)
                      typed
                          ? TypedText(subtitle!, style: context.text.bodySmall)
                          : Text(subtitle!, style: context.text.bodySmall),
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: Gap.sm), trailing!],
              if (locked)
                Pill(context.l('Not in plan', 'خارج الباقة'), icon: AppIcons.lockSimple)
              else if (onTap != null && trailing == null && !danger)
                const Icon(AppIcons.caretRight, size: 18, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Rows in one card, split by hairlines.
class RowGroup extends StatelessWidget {
  const RowGroup({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            for (final (index, child) in children.indexed) ...[
              if (index > 0) const Divider(),
              child,
            ],
          ],
        ),
      );
}

/// A quiet explanation or warning inside a screen.
class Notice extends StatelessWidget {
  const Notice(
    this.message, {
    this.tone = Tone.info,
    this.icon,
    this.action,
    this.onAction,
    this.typed = false,
    super.key,
  });

  final String message;

  /// The message is text someone typed; see [TypedText].
  final bool typed;
  final Tone tone;
  final IconData? icon;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final (color, background) = toneColors(tone);
    final warns = tone == Tone.danger || tone == Tone.warning;
    return Semantics(
      liveRegion: tone == Tone.danger,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: background,
          borderRadius: const BorderRadius.all(Radii.md),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                icon ?? (warns ? AppIcons.warningCircle : AppIcons.info),
                size: 18,
                color: color,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  typed
                      ? TypedText(message, style: context.text.bodyMedium!.tint(color))
                      : Text(message, style: context.text.bodyMedium!.tint(color)),
                  if (action != null)
                    InkWell(
                      onTap: onAction,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(action!, style: context.text.titleSmall!.tint(color)),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
