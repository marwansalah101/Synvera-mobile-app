import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/api/api_exception.dart';
import '../core/error_text.dart';
import '../core/i18n.dart';
import '../core/icons.dart';
import '../core/theme.dart';
import 'basics.dart';

/// Says what is empty and what to do about it.
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.title,
    this.message,
    this.icon = AppIcons.clipboardText,
    this.action,
    this.onAction,
    this.compact = false,
    super.key,
  });

  final String title;
  final String? message;
  final IconData icon;
  final String? action;
  final VoidCallback? onAction;
  final bool compact;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.symmetric(vertical: compact ? Gap.xl : 48, horizontal: Gap.xl),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: const BoxDecoration(color: AppColors.navyTint, shape: BoxShape.circle),
              child: Icon(icon, size: 24, color: AppColors.navy),
            ),
            const SizedBox(height: Gap.md),
            Text(title, textAlign: TextAlign.center, style: context.text.titleMedium),
            if (message != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  message!,
                  textAlign: TextAlign.center,
                  style: context.text.bodySmall,
                ),
              ),
            if (action != null)
              Padding(
                padding: const EdgeInsets.only(top: Gap.lg),
                child: AppButton(action!, onPressed: onAction, expand: false, small: true),
              ),
          ],
        ),
      );
}

class ErrorState extends StatelessWidget {
  const ErrorState({required this.error, required this.onRetry, super.key});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final e = error;
    final refused = e is ApiException && (e.isPlanLocked || e.status == 403);
    final offline = e is ApiException && e.isOffline;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: Gap.xl),
      child: Column(
        children: [
          Icon(
            offline
                ? AppIcons.wifiSlash
                : refused
                    ? AppIcons.lockSimple
                    : AppIcons.warningCircle,
            size: 32,
            color: AppColors.muted,
          ),
          const SizedBox(height: Gap.md),
          Text(
            errorText(context.l, error),
            textAlign: TextAlign.center,
            style: context.text.bodyMedium,
          ),
          if (!refused) ...[
            const SizedBox(height: Gap.lg),
            AppButton(
              context.l.retry,
              icon: AppIcons.arrowClockwise,
              kind: ButtonKind.secondary,
              expand: false,
              small: true,
              onPressed: onRetry,
            ),
          ],
        ],
      ),
    );
  }
}

/// Placeholder shapes while the first load runs.
class LoadingRows extends StatefulWidget {
  const LoadingRows({this.count = 4, this.height = 72, super.key});

  final int count;
  final double height;

  @override
  State<LoadingRows> createState() => _LoadingRowsState();
}

class _LoadingRowsState extends State<LoadingRows> with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    lowerBound: 0.45,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse
        ..stop()
        ..value = 0.8;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: context.l('Loading', 'جارٍ التحميل'),
        child: FadeTransition(
          opacity: _pulse,
          child: Column(
            children: [
              for (var i = 0; i < widget.count; i++)
                Container(
                  height: widget.height,
                  margin: const EdgeInsets.only(bottom: Gap.md),
                  decoration: const BoxDecoration(
                    color: Color(0xFFE9EDF2),
                    borderRadius: BorderRadius.all(Radii.lg),
                  ),
                ),
            ],
          ),
        ),
      );
}

/// Shows a provider's data. Once something has loaded it stays on screen
/// during refreshes, with a note if the latest one failed.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    required this.value,
    required this.onRetry,
    required this.builder,
    this.loading = const LoadingRows(),
    super.key,
  });

  final AsyncValue<T> value;
  final VoidCallback onRetry;
  final Widget Function(T data) builder;
  final Widget loading;

  @override
  Widget build(BuildContext context) {
    final error = value.error;
    if (value.hasValue) {
      final content = builder(value.requireValue);
      if (error == null) return content;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [StaleNotice(onRetry: onRetry), content],
      );
    }
    if (error != null) return ErrorState(error: error, onRetry: onRetry);
    return loading;
  }
}

class StaleNotice extends StatelessWidget {
  const StaleNotice({required this.onRetry, super.key});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Gap.md),
        child: Notice(
          context.l('Showing the last data loaded. The latest refresh failed.',
              'تظهر آخر بيانات محمّلة. لم ينجح التحديث الأخير.'),
          tone: Tone.warning,
          icon: AppIcons.wifiSlash,
          action: context.l.retry,
          onAction: onRetry,
        ),
      );
}
