import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/api/api_exception.dart';
import '../core/data.dart';
import '../core/error_text.dart';
import '../core/i18n.dart';
import '../core/icons.dart';
import '../core/theme.dart';
import 'basics.dart';
import 'states.dart';

/// The widest a screen's content gets, so tablets stay readable.
const maxContentWidth = 640.0;

/// A screen that scrolls, with an optional pinned action at the bottom.
class AppPage extends StatelessWidget {
  const AppPage({
    required this.title,
    required this.children,
    this.subtitle,
    this.leading,
    this.actions = const [],
    this.bottom,
    this.onRefresh,
    this.fab,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget> actions;
  final List<Widget> children;

  /// The screen's one primary action.
  final Widget? bottom;
  final Future<void> Function()? onRefresh;
  final Widget? fab;

  @override
  Widget build(BuildContext context) {
    final list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(Gap.lg, Gap.lg, Gap.lg, fab == null ? Gap.xxl : 96),
      children: [
        for (final child in children) ContentWidth(child: child),
      ],
    );
    return Scaffold(
      appBar: AppTopBar(title: title, subtitle: subtitle, leading: leading, actions: actions),
      floatingActionButton: fab,
      body: Column(
        children: [
          Expanded(
            child: onRefresh == null
                ? list
                : RefreshIndicator(onRefresh: onRefresh!, color: AppColors.navy, child: list),
          ),
          if (bottom != null) BottomBar(child: bottom!),
        ],
      ),
    );
  }
}

class ContentWidth extends StatelessWidget {
  const ContentWidth({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
        heightFactor: 1,
        // Full width on a phone, a centred column on a tablet.
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maxContentWidth),
          child: SizedBox(width: double.infinity, child: child),
        ),
      );
}

class BottomBar extends StatelessWidget {
  const BottomBar({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: Gap.md),
            child: ContentWidth(child: child),
          ),
        ),
      );
}

class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTopBar({
    required this.title,
    this.subtitle,
    this.leading,
    this.actions = const [],
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    return AppBar(
      toolbarHeight: 64,
      automaticallyImplyLeading: false,
      titleSpacing: canPop && leading == null ? 0 : Gap.lg,
      leading: canPop && leading == null
          ? IconButton(
              tooltip: context.l('Back', 'رجوع'),
              icon: const Icon(AppIcons.caretLeft),
              onPressed: () => Navigator.of(context).maybePop(),
            )
          : null,
      title: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: Gap.md)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.labelMedium,
                  ),
              ],
            ),
          ),
        ],
      ),
      actions: [...actions, const SizedBox(width: Gap.sm)],
    );
  }
}

class TopBarAction extends StatelessWidget {
  const TopBarAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.badge = 0,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final int badge;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Badge(
          isLabelVisible: badge > 0,
          label: Text(badge > 99 ? '99+' : '$badge'),
          backgroundColor: AppColors.accent,
          child: Icon(icon, color: AppColors.navy),
        ),
      );
}

/// Keeps a screen current: reloads its topics every 20 seconds while it is in
/// front, and at once when the app comes back.
class AutoRefresh extends ConsumerStatefulWidget {
  const AutoRefresh({
    required this.topics,
    required this.child,
    this.every = const Duration(seconds: 20),
    super.key,
  });

  final List<Topic> topics;
  final Duration every;
  final Widget child;

  @override
  ConsumerState<AutoRefresh> createState() => _AutoRefreshState();
}

class _AutoRefreshState extends ConsumerState<AutoRefresh> with WidgetsBindingObserver {
  Timer? _timer;
  bool _onTop = true;
  bool _resumed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // False while another tab or a page above covers this screen.
    final onTop = TickerMode.valuesOf(context).enabled && (ModalRoute.isCurrentOf(context) ?? true);
    if (onTop && !_onTop) _refresh();
    _onTop = onTop;
    _schedule();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (resumed && !_resumed && _onTop) _refresh();
    _resumed = resumed;
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = _onTop && _resumed ? Timer.periodic(widget.every, (_) => _refresh()) : null;
  }

  void _refresh() => scheduleMicrotask(() {
        if (mounted) ref.changed(widget.topics);
      });

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// A long list that loads page by page and reloads when its topics change.
class PagedList<T> extends ConsumerStatefulWidget {
  const PagedList({
    required this.queryKey,
    required this.topics,
    required this.load,
    required this.itemBuilder,
    required this.empty,
    this.header = const [],
    this.onLoaded,
    this.bottomPadding = Gap.xxl,
    super.key,
  });

  /// The filters. A different key starts again from the first page.
  final Object queryKey;
  final List<Topic> topics;
  final Future<Paged<T>> Function(int page) load;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final Widget empty;
  final List<Widget> header;
  final ValueChanged<Paged<T>>? onLoaded;
  final double bottomPadding;

  @override
  ConsumerState<PagedList<T>> createState() => _PagedListState<T>();
}

class _PagedListState<T> extends ConsumerState<PagedList<T>> {
  List<T>? _items;
  Object? _error;
  int _page = 0;
  bool _hasMore = true;
  bool _loading = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_reload());
  }

  @override
  void didUpdateWidget(PagedList<T> old) {
    super.didUpdateWidget(old);
    if (old.queryKey != widget.queryKey) {
      _items = null;
      unawaited(_reload());
    }
  }

  /// Loads again everything already on screen, so a refresh does not jump.
  Future<void> _reload() async {
    final generation = ++_generation;
    final pages = _items == null || _page == 0 ? 1 : _page;
    _loading = true;
    try {
      final items = <T>[];
      var hasMore = true;
      var page = 0;
      while (page < pages && hasMore) {
        final result = await widget.load(page + 1);
        if (!mounted || generation != _generation) return;
        page++;
        items.addAll(result.items);
        hasMore = result.hasMore;
        if (page == 1) widget.onLoaded?.call(result);
      }
      setState(() {
        _items = items;
        _page = page;
        _hasMore = hasMore;
        _error = null;
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  Future<void> _more() async {
    if (_loading || !_hasMore || _items == null) return;
    final generation = _generation;
    setState(() => _loading = true);
    try {
      final result = await widget.load(_page + 1);
      if (!mounted || generation != _generation) return;
      setState(() {
        _items = [..._items!, ...result.items];
        _page++;
        _hasMore = result.hasMore;
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  void _retry() {
    setState(() => _error = null);
    unawaited(_reload());
  }

  @override
  Widget build(BuildContext context) {
    for (final topic in widget.topics) {
      ref.listen(dataVersionProvider(topic), (_, _) => unawaited(_reload()));
    }
    final items = _items;
    final body = <Widget>[
      if (items == null && _error != null)
        ErrorState(error: _error!, onRetry: _retry)
      else if (items == null)
        const LoadingRows(count: 6)
      else ...[
        if (_error != null) StaleNotice(onRetry: _retry),
        if (items.isEmpty) widget.empty,
      ],
    ];
    final lead = [...widget.header, ...body];
    final count = items?.length ?? 0;
    final showsMore = count > 0 && _hasMore && _error == null;

    return RefreshIndicator(
      onRefresh: _reload,
      color: AppColors.navy,
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification.metrics.axis == Axis.vertical &&
              notification.metrics.extentAfter < 400 &&
              _error == null) {
            unawaited(_more());
          }
          return false;
        },
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(Gap.lg, Gap.lg, Gap.lg, widget.bottomPadding),
          itemCount: lead.length + count + (showsMore ? 1 : 0),
          itemBuilder: (context, index) {
            if (index < lead.length) return ContentWidth(child: lead[index]);
            final position = index - lead.length;
            if (position == count) {
              return Padding(
                padding: const EdgeInsets.all(Gap.lg),
                child: Center(
                  child: _loading
                      ? const SizedBox.square(
                          dimension: 24,
                          child: CircularProgressIndicator(strokeWidth: 2.4),
                        )
                      : TextButton(
                          onPressed: _more,
                          child: Text(context.l('Show more', 'عرض المزيد')),
                        ),
                ),
              );
            }
            return ContentWidth(
              child: Padding(
                padding: const EdgeInsets.only(bottom: Gap.md),
                child: widget.itemBuilder(context, items![position]),
              ),
            );
          },
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Sheets, dialogs and messages
// -----------------------------------------------------------------------------

Future<T?> showAppSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
  String? subtitle,
}) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: maxContentWidth),
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(Gap.lg, Gap.md, Gap.sm, Gap.sm),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: context.text.titleLarge),
                        if (subtitle != null) Text(subtitle, style: context.text.bodySmall),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: context.l.close,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(AppIcons.x, size: 20),
                  ),
                ],
              ),
            ),
            const Divider(),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(Gap.lg),
                child: builder(context),
              ),
            ),
          ],
        ),
      ),
    );

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Asks before something that cannot be undone, or that reaches a patient.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
  bool danger = false,
}) async {
  final answer = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actionsPadding: const EdgeInsets.fromLTRB(Gap.lg, 0, Gap.lg, Gap.lg),
      actions: [
        Row(
          children: [
            Expanded(
              child: AppButton(
                context.l('Go back', 'رجوع'),
                kind: ButtonKind.secondary,
                small: true,
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ),
            const SizedBox(width: Gap.md),
            Expanded(
              child: AppButton(
                action,
                kind: danger ? ButtonKind.danger : ButtonKind.primary,
                small: true,
                onPressed: () => Navigator.of(context).pop(true),
              ),
            ),
          ],
        ),
      ],
    ),
  );
  return answer ?? false;
}

/// Running a write from a form: one at a time, with the error kept on screen.
mixin Submitting<W extends ConsumerStatefulWidget> on ConsumerState<W> {
  bool busy = false;
  Object? submitError;

  /// Returns true when [action] finished.
  Future<bool> submit(Future<void> Function() action, {List<Topic> changes = const []}) async {
    if (busy) return false;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      busy = true;
      submitError = null;
    });
    try {
      await action();
      if (mounted) {
        ref.changed(changes);
        setState(() => busy = false);
      }
      return true;
    } on Object catch (error) {
      if (mounted) {
        if (_isStale(error)) ref.changed(changes);
        setState(() {
          busy = false;
          submitError = error;
        });
      }
      return false;
    }
  }

  Widget get submitNotice => submitError == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(bottom: Gap.md),
          child: Notice(errorText(context.l, submitError!), tone: Tone.danger),
        );
}

/// Runs a one-tap action from a list and reports the result in a message.
Future<bool> runAction(
  BuildContext context,
  WidgetRef ref,
  Future<void> Function() action, {
  List<Topic> changes = const [],
  String? done,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final l = context.l;
  void say(String text) => messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
  try {
    await action();
    if (context.mounted) ref.changed(changes);
    if (done != null) say(done);
    return true;
  } on Object catch (error) {
    if (context.mounted && _isStale(error)) ref.changed(changes);
    say(errorText(l, error));
    return false;
  }
}

/// The record moved on while this screen was open, so reload it.
bool _isStale(Object error) =>
    error is ApiException && (error.status == 404 || error.status == 409);
