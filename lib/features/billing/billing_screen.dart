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
import '../schedule/pickers.dart';
import 'billing_data.dart';
import 'billing_widgets.dart';

enum _Filter {
  all(null),
  unpaid('unpaid'),
  paid('paid'),
  refunded('refunded');

  const _Filter(this.status);

  final String? status;

  String label(L10n l) => switch (this) {
        all => l.all,
        unpaid => l('Unpaid', 'غير مدفوعة'),
        paid => l('Paid', 'مدفوعة'),
        refunded => l('Refunded', 'مستردة'),
      };
}

class BillingScreen extends ConsumerStatefulWidget {
  const BillingScreen({super.key});

  @override
  ConsumerState<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends ConsumerState<BillingScreen> {
  final _debounce = Debouncer();
  _Filter _filter = _Filter.all;
  String _search = '';

  @override
  void dispose() {
    _debounce.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final viewer = ref.watch(viewerProvider);
    final api = ref.watch(billingApiProvider);
    return Scaffold(
      appBar: AppTopBar(title: l('Billing', 'الفواتير')),
      floatingActionButton: viewer.can(Permission.logPayments)
          ? AddButton(
              l('New invoice', 'فاتورة جديدة'),
              onPressed: () => context.push('/invoices/new'),
            )
          : null,
      body: PagedList<Invoice>(
        queryKey: (_filter, _search),
        topics: const [Topic.billing],
        bottomPadding: 96,
        // The server returns every invoice at once.
        load: (_) async {
          ref.invalidate(billingSummaryProvider);
          return Paged(
            await api.invoices(status: _filter.status, search: _search),
            hasMore: false,
          );
        },
        header: [
          const _Today(),
          const SizedBox(height: Gap.xl),
          SearchField(
            hint: l('Patient name or phone', 'اسم المريض أو هاتفه'),
            onChanged: (value) => _debounce(() => setState(() => _search = value)),
          ),
          const SizedBox(height: Gap.md),
          FilterBar(
            options: {for (final filter in _Filter.values) filter: filter.label(l)},
            value: _filter,
            onChanged: (value) => setState(() => _filter = value),
          ),
          const SizedBox(height: Gap.lg),
        ],
        empty: EmptyState(
          icon: AppIcons.receipt,
          title: _search.isNotEmpty
              ? l('Nothing matches this search', 'لا توجد نتائج لهذا البحث')
              : _filter == _Filter.unpaid
                  ? l('Every invoice is paid', 'كل الفواتير مدفوعة')
                  : l('No invoices here yet', 'لا توجد فواتير هنا بعد'),
        ),
        itemBuilder: (context, invoice) => InvoiceTile(invoice, key: ValueKey(invoice.id)),
      ),
    );
  }
}

class _Today extends ConsumerWidget {
  const _Today();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    return AsyncView(
      value: ref.watch(billingSummaryProvider),
      onRetry: () => ref.invalidate(billingSummaryProvider),
      loading: const LoadingRows(count: 2, height: 92),
      builder: (summary) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TileGrid(
            children: [
              StatTile(
                label: l('Collected today', 'المحصّل اليوم'),
                value: l.money(summary.collected),
                icon: AppIcons.handCoins,
                tone: Tone.success,
                note: l('${summary.payments} invoices', '${summary.payments} فاتورة'),
              ),
              StatTile(
                label: l('Unpaid today', 'غير مدفوع اليوم'),
                value: l.money(summary.unpaid),
                icon: AppIcons.hourglassMedium,
                tone: Tone.warning,
                note: l('${summary.unpaidCount} invoices', '${summary.unpaidCount} فاتورة'),
              ),
              StatTile(
                label: l('Expenses today', 'مصروفات اليوم'),
                value: l.money(summary.expenses),
                icon: AppIcons.shoppingCart,
                note: l('Open expenses', 'فتح المصروفات'),
                noteTone: Tone.info,
                onTap: () => context.push('/expenses'),
              ),
              StatTile(
                label: l('Left after expenses', 'الصافي بعد المصروفات'),
                value: l.money(summary.net),
                icon: AppIcons.scales,
              ),
            ],
          ),
          if (summary.collected > 0)
            Padding(
              padding: const EdgeInsets.only(top: Gap.md),
              child: AppCard(
                padding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: Gap.sm),
                child: Column(
                  children: [
                    for (final entry in summary.byMethod.entries)
                      if (entry.value > 0)
                        DetailRow(paymentMethodLabel(l, entry.key), l.money(entry.value)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
