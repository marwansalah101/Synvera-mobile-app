import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/i18n.dart';
import '../core/icons.dart';
import '../core/theme.dart';
import 'basics.dart';
import 'fields.dart';
import 'page.dart';
import 'states.dart';

/// Picks one row from a list that is already on the phone, searched as typed.
Future<T?> pickOne<T>(
  BuildContext context, {
  required String hint,
  required ProviderListenable<AsyncValue<List<T>>> source,
  required VoidCallback onRetry,
  required String Function(T item) searchText,
  required Widget Function(BuildContext context, T item, VoidCallback onTap) row,
  required String emptyTitle,
}) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: maxContentWidth),
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.9,
        child: _Picker<T>(
          hint: hint,
          source: source,
          onRetry: onRetry,
          searchText: searchText,
          row: row,
          emptyTitle: emptyTitle,
        ),
      ),
    );

class _Picker<T> extends ConsumerStatefulWidget {
  const _Picker({
    required this.hint,
    required this.source,
    required this.onRetry,
    required this.searchText,
    required this.row,
    required this.emptyTitle,
  });

  final String hint;
  final ProviderListenable<AsyncValue<List<T>>> source;
  final VoidCallback onRetry;
  final String Function(T item) searchText;
  final Widget Function(BuildContext context, T item, VoidCallback onTap) row;
  final String emptyTitle;

  @override
  ConsumerState<_Picker<T>> createState() => _PickerState<T>();
}

class _PickerState<T> extends ConsumerState<_Picker<T>> {
  String _search = '';

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(Gap.lg, Gap.md, Gap.sm, Gap.sm),
              child: Row(
                children: [
                  Expanded(
                    child: SearchField(
                      hint: widget.hint,
                      onChanged: (value) => setState(() => _search = value.trim().toLowerCase()),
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
            Expanded(
              child: ref.watch(widget.source).when(
                    skipLoadingOnReload: true,
                    loading: () => const SingleChildScrollView(
                      padding: EdgeInsets.all(Gap.lg),
                      child: LoadingRows(count: 6, height: 56),
                    ),
                    error: (error, _) => SingleChildScrollView(
                      child: ErrorState(error: error, onRetry: widget.onRetry),
                    ),
                    data: _list,
                  ),
            ),
          ],
        ),
      );

  Widget _list(List<T> all) {
    final items = _search.isEmpty
        ? all
        : all.where((item) => widget.searchText(item).toLowerCase().contains(_search)).toList();
    if (items.isEmpty) {
      return SingleChildScrollView(
        child: EmptyState(
          icon: AppIcons.magnifyingGlass,
          title: all.isEmpty
              ? widget.emptyTitle
              : context.l('Nothing matches this search', 'لا توجد نتائج لهذا البحث'),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: Gap.xl),
      itemCount: items.length,
      separatorBuilder: (_, _) => const Divider(),
      itemBuilder: (context, index) => widget.row(
        context,
        items[index],
        () => Navigator.of(context).pop(items[index]),
      ),
    );
  }
}

/// A row inside a picker: name, detail, and a figure at the end.
class PickerRow extends StatelessWidget {
  const PickerRow({
    required this.title,
    required this.onTap,
    this.subtitle,
    this.figure,
    this.enabled = true,
    super.key,
  });

  final String title;
  final String? subtitle;
  final String? figure;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: enabled ? 1 : 0.5,
        child: LinkRow(
          title: title,
          subtitle: subtitle,
          onTap: enabled ? onTap : null,
          trailing: figure == null
              ? null
              : Text(figure!, style: context.text.titleSmall!.tab.tint(AppColors.navy)),
        ),
      );
}
