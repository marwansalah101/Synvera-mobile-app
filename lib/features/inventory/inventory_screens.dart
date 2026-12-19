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
import '../../widgets/fields.dart';
import '../../widgets/page.dart';
import '../../widgets/states.dart';
import 'inventory_data.dart';
import 'inventory_forms.dart';

enum _Filter { all, attention, medication, supplies, equipment }

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  _Filter _filter = _Filter.all;
  String _search = '';

  bool _shows(StockItem item, DateTime today) {
    final matches = switch (_filter) {
      _Filter.all => true,
      _Filter.attention => item.alert(const L10n(arabic: false), today) != null,
      _ => item.category == _filter.name,
    };
    return matches &&
        (_search.isEmpty || '${item.name} ${item.nameAr}'.toLowerCase().contains(_search));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final viewer = ref.watch(viewerProvider);
    final manages = viewer.can(Permission.manageInventory);
    final value = ref.watch(stockProvider);
    final today = dateOnly(cairoNow());
    final attention =
        value.value?.where((item) => item.alert(l, today) != null).length ?? 0;
    return AppPage(
      title: l('Inventory', 'المخزون'),
      onRefresh: () => ref.refresh(stockProvider.future),
      actions: [
        TopBarAction(
          icon: AppIcons.clockCounterClockwise,
          tooltip: l('Stock history', 'سجل المخزون'),
          onPressed: () => context.push('/inventory/history'),
        ),
      ],
      fab: manages
          ? AddButton(l('Add item', 'إضافة صنف'), onPressed: () => showItemForm(context, null))
          : null,
      children: [
        if (viewer.isDoctor) _Carried(viewer.id),
        if (manages)
          Padding(
            padding: const EdgeInsets.only(bottom: Gap.lg),
            child: RowGroup(
              children: [
                LinkRow(
                  icon: AppIcons.stethoscope,
                  title: l('Stock with doctors', 'المخزون مع الأطباء'),
                  onTap: () => context.push('/inventory/doctors'),
                ),
              ],
            ),
          ),
        SearchField(
          hint: l('Search stock', 'ابحث في المخزون'),
          onChanged: (text) => setState(() => _search = text.trim().toLowerCase()),
        ),
        const SizedBox(height: Gap.md),
        FilterBar<_Filter>(
          options: {
            _Filter.all: l.all,
            _Filter.attention: l('Needs attention', 'يحتاج انتباه'),
            for (final filter in [_Filter.medication, _Filter.supplies, _Filter.equipment])
              filter: itemCategoryLabel(l, filter.name),
          },
          counts: {if (attention > 0) _Filter.attention: attention},
          value: _filter,
          onChanged: (filter) => setState(() => _filter = filter),
        ),
        const SizedBox(height: Gap.lg),
        AsyncView(
          value: value,
          onRetry: () => ref.invalidate(stockProvider),
          loading: const LoadingRows(count: 6),
          builder: (all) {
            final items = [
              for (final item in all)
                if (_shows(item, today)) item,
            ];
            if (items.isEmpty) {
              return EmptyState(
                icon: AppIcons.package,
                title: all.isEmpty
                    ? l('No stock yet', 'لا يوجد مخزون بعد')
                    : _filter == _Filter.attention && _search.isEmpty
                        ? l('Nothing needs attention', 'لا شيء يحتاج انتباه')
                        : l('Nothing matches this search', 'لا توجد نتائج لهذا البحث'),
              );
            }
            return RowGroup(
              children: [for (final item in items) _StockRow(item, today)],
            );
          },
        ),
      ],
    );
  }
}

class _StockRow extends StatelessWidget {
  const _StockRow(this.item, this.today);

  final StockItem item;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final alert = item.alert(l, today);
    return LinkRow(
      title: item.label(l),
      subtitle: '${itemCategoryLabel(l, item.category)}  ·  ${l.money(item.price)}',
      onTap: () => context.push('/inventory/item/${item.id}'),
      trailing: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 150),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              item.amount(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.titleSmall!.tab,
            ),
            if (alert != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Pill(alert.$1, tone: alert.$2),
              ),
          ],
        ),
      ),
    );
  }
}

/// What the signed-in doctor carries, with a way to record using it.
class _Carried extends ConsumerWidget {
  const _Carried(this.doctorId);

  final String doctorId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final stock = ref.watch(doctorStockProvider(doctorId)).value ?? const [];
    if (stock.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l('With you', 'معك'), style: context.text.titleMedium!.tint(AppColors.title)),
          const SizedBox(height: Gap.sm),
          RowGroup(
            children: [
              for (final row in stock)
                LinkRow(
                  title: l.name(row.name, row.nameAr),
                  subtitle: '${formatNumber(row.quantity)} ${row.unit}',
                  trailing: AppButton(
                    l('Use', 'استخدام'),
                    kind: ButtonKind.secondary,
                    small: true,
                    expand: false,
                    onPressed: () => showMoveStock(context, StockMove.use, row: row),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class DoctorStockScreen extends ConsumerWidget {
  const DoctorStockScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final provider = doctorStockProvider(null);
    return AppPage(
      title: l('Stock with doctors', 'المخزون مع الأطباء'),
      onRefresh: () => ref.refresh(provider.future),
      children: [
        AsyncView(
          value: ref.watch(provider),
          onRetry: () => ref.invalidate(provider),
          builder: (stock) {
            if (stock.isEmpty) {
              return EmptyState(
                icon: AppIcons.package,
                title: l('No doctor carries stock', 'لا يوجد مخزون مع الأطباء'),
                message: l('Open an item and choose Give to doctor.',
                    'افتح أي صنف واختر تسليم لطبيب.'),
              );
            }
            final byDoctor = <String, List<DoctorStock>>{};
            for (final row in stock) {
              byDoctor.putIfAbsent(row.doctorId, () => []).add(row);
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final rows in byDoctor.values) ...[
                  SectionHeader(l.name(rows.first.doctorName, rows.first.doctorNameAr)),
                  RowGroup(
                    children: [
                      for (final row in rows)
                        LinkRow(
                          title: l.name(row.name, row.nameAr),
                          subtitle: '${formatNumber(row.quantity)} ${row.unit}',
                          trailing: AppButton(
                            l('Return', 'إرجاع'),
                            kind: ButtonKind.secondary,
                            small: true,
                            expand: false,
                            onPressed: () => showMoveStock(context, StockMove.giveBack, row: row),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class StockItemScreen extends ConsumerWidget {
  const StockItemScreen(this.itemId, {super.key});

  final String itemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final manages = ref.watch(viewerProvider).can(Permission.manageInventory);
    final value = ref.watch(
      stockProvider.select(
        (stock) => stock.whenData(
          (items) => items.where((item) => item.id == itemId).firstOrNull,
        ),
      ),
    );
    final item = value.value;
    return AppPage(
      title: item?.label(l) ?? l('Stock item', 'صنف'),
      subtitle: item == null ? null : itemCategoryLabel(l, item.category),
      onRefresh: () => ref.refresh(stockProvider.future),
      actions: [
        if (manages && item != null)
          TopBarAction(
            icon: AppIcons.pencilSimple,
            tooltip: l.edit,
            onPressed: () => showItemForm(context, item),
          ),
      ],
      bottom: manages && item != null
          ? AppButton(
              l('Restock', 'إضافة مخزون'),
              icon: AppIcons.plus,
              onPressed: () => showMoveStock(context, StockMove.restock, item: item),
            )
          : null,
      children: [
        AsyncView(
          value: value,
          onRetry: () => ref.invalidate(stockProvider),
          builder: (item) => item == null
              ? EmptyState(
                  icon: AppIcons.package,
                  title: l('This item was removed', 'تم حذف هذا الصنف'),
                )
              : _ItemDetails(item, manages: manages),
        ),
      ],
    );
  }
}

class _ItemDetails extends ConsumerWidget {
  const _ItemDetails(this.item, {required this.manages});

  final StockItem item;
  final bool manages;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final alert = item.alert(l, dateOnly(cairoNow()));
    final logs = [
      for (final log in ref.watch(stockLogsProvider).value ?? const <StockLog>[])
        if (log.itemId == item.id) log,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l('In stock', 'المتاح'), style: context.text.labelMedium),
              Row(
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(item.amount(), style: context.text.displaySmall!.tab),
                    ),
                  ),
                  if (alert != null) ...[
                    const SizedBox(width: Gap.sm),
                    Pill(alert.$1, tone: alert.$2),
                  ],
                ],
              ),
              const Divider(height: Gap.xl),
              DetailRow(
                l('Warn at', 'تنبيه عند'),
                '${formatNumber(item.minStock)} ${item.unit}',
              ),
              DetailRow(l('Cost', 'سعر الشراء'), l.money(item.cost)),
              DetailRow(l('Price', 'سعر البيع'), l.money(item.price)),
              if (item.expiry != null)
                DetailRow(l('Expires', 'تاريخ الانتهاء'), l.dayIso(item.expiry)),
              if (item.batch != null)
                DetailRow(l('Batch', 'رقم التشغيلة'), item.batch!, ltr: true),
            ],
          ),
        ),
        if (manages) ...[
          const SizedBox(height: Gap.lg),
          RowGroup(
            children: [
              LinkRow(
                icon: AppIcons.arrowsLeftRight,
                title: l('Give to doctor', 'تسليم لطبيب'),
                onTap: item.quantity < 1
                    ? null
                    : () => showMoveStock(context, StockMove.give, item: item),
              ),
              LinkRow(
                icon: AppIcons.trash,
                title: l('Remove from stock', 'حذف من المخزون'),
                danger: true,
                onTap: () async {
                  final router = GoRouter.of(context);
                  final sure = await confirm(
                    context,
                    title: l('Remove ${item.label(l)}?', 'حذف ${item.label(l)}؟'),
                    message: l('It disappears from stock. Past visits keep it.',
                        'سيختفي من المخزون، وتبقى الزيارات السابقة كما هي.'),
                    action: l('Remove', 'حذف'),
                    danger: true,
                  );
                  if (!sure || !context.mounted) return;
                  final done = await runAction(
                    context,
                    ref,
                    () => ref.read(inventoryApiProvider).delete(item.id),
                    changes: const [Topic.inventory],
                  );
                  if (done) router.pop();
                },
              ),
            ],
          ),
        ],
        if (logs.isNotEmpty) ...[
          SectionHeader(l('History', 'السجل')),
          RowGroup(children: [for (final log in logs.take(20)) _LogRow(log, showItem: false)]),
        ],
      ],
    );
  }
}

class _LogRow extends StatelessWidget {
  const _LogRow(this.log, {this.showItem = true});

  final StockLog log;
  final bool showItem;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return LinkRow(
      title: showItem ? l.name(log.name, log.nameAr) : log.label(l),
      subtitle: [if (showItem) log.label(l), l.moment(log.at)].join('  ·  '),
      trailing: Text(
        '${log.isIncoming ? '+' : '-'}${formatNumber(log.quantity.abs())} ${log.unit}',
        textDirection: TextDirection.ltr,
        style: context.text.titleSmall!.tab
            .tint(log.isIncoming ? AppColors.success : AppColors.ink),
      ),
    );
  }
}

class StockHistoryScreen extends ConsumerWidget {
  const StockHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    return AppPage(
      title: l('Stock history', 'سجل المخزون'),
      onRefresh: () => ref.refresh(stockLogsProvider.future),
      children: [
        AsyncView(
          value: ref.watch(stockLogsProvider),
          onRetry: () => ref.invalidate(stockLogsProvider),
          loading: const LoadingRows(count: 6),
          builder: (logs) => logs.isEmpty
              ? EmptyState(
                  icon: AppIcons.clockCounterClockwise,
                  title: l('Nothing has moved yet', 'لا توجد حركة بعد'),
                )
              : RowGroup(children: [for (final log in logs) _LogRow(log)]),
        ),
      ],
    );
  }
}
