import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/icons.dart';
import '../../core/json.dart';
import '../../core/permissions.dart';
import '../../core/session/session.dart';
import '../../core/theme.dart';
import '../../widgets/basics.dart';
import '../../widgets/fields.dart';
import '../../widgets/page.dart';
import '../../widgets/states.dart';
import '../schedule/pickers.dart';
import '../team/team_data.dart';

typedef _AuditQuery = ({String month, bool flagged, String search});

final _auditProvider = FutureProvider.autoDispose.family<List<Json>, _AuditQuery>((ref, query) async {
  final json = asJson(await ref.watch(apiProvider).get('/api/audit', query: {
    'month': query.month,
    'flaggedOnly': query.flagged ? 'true' : null,
    'search': query.search.isEmpty ? null : query.search,
    'limit': 200,
  }));
  return json?.rows('entries') ?? const [];
});

/// Who changed what in the clinic, month by month. The owner's view only.
class AuditScreen extends ConsumerStatefulWidget {
  const AuditScreen({super.key});

  @override
  ConsumerState<AuditScreen> createState() => _AuditScreenState();
}

class _AuditScreenState extends ConsumerState<AuditScreen> {
  final _debounce = Debouncer();
  late final _months = [
    for (var back = 0; back < 6; back++)
      DateTime.utc(cairoNow().year, cairoNow().month - back),
  ];
  late String _month = _key(_months.first);
  bool _flagged = false;
  String _search = '';

  static String _key(DateTime month) => isoDay(month).substring(0, 7);

  @override
  void dispose() {
    _debounce.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final query = (month: _month, flagged: _flagged, search: _search);
    return AppPage(
      title: l('Audit log', 'سجل التدقيق'),
      onRefresh: () => ref.refresh(_auditProvider(query).future),
      children: [
        FilterBar<String>(
          options: {for (final month in _months) _key(month): '${l.month(month)} ${month.year}'},
          value: _month,
          onChanged: (month) => setState(() => _month = month),
        ),
        const SizedBox(height: Gap.md),
        SearchField(
          hint: l('Search changes', 'ابحث في التغييرات'),
          onChanged: (text) => _debounce(() => setState(() => _search = text.trim())),
        ),
        const SizedBox(height: Gap.sm),
        ChoicePill(
          label: l('Flagged only', 'المُعلَّم فقط'),
          selected: _flagged,
          onTap: () => setState(() => _flagged = !_flagged),
        ),
        const SizedBox(height: Gap.lg),
        AsyncView(
          value: ref.watch(_auditProvider(query)),
          onRetry: () => ref.invalidate(_auditProvider(query)),
          loading: const LoadingRows(count: 6, height: 64),
          builder: (entries) => entries.isEmpty
              ? EmptyState(
                  icon: AppIcons.shieldCheck,
                  title: _flagged
                      ? l('Nothing was flagged this month', 'لا يوجد شيء مُعلَّم هذا الشهر')
                      : l('No changes recorded', 'لا توجد تغييرات مسجلة'),
                )
              : RowGroup(children: [for (final entry in entries) _Entry(entry)]),
        ),
      ],
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry(this.entry);

  final Json entry;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final actor = entry.object('actor');
    final who = l.name(actor?.str('name'), actor?.str('name_ar'));
    final role = Role.parse(entry.str('actor_role'));
    return LinkRow(
      title: entry.str('summary') ?? '${entry.text('action')} ${entry.text('table_name')}',
      subtitle: [
        [if (who.isNotEmpty) who, if (role != null) roleLabel(l, role)].join(' · '),
        l.moment(entry.time('created_at')),
        if (entry.flag('flagged') && entry.str('flag_reason') != null) entry.str('flag_reason')!,
      ].where((part) => part.isNotEmpty).join('\n'),
      trailing: entry.flag('flagged')
          ? Pill(l('Flagged', 'مُعلَّم'), tone: Tone.warning, icon: AppIcons.warning)
          : null,
    );
  }
}

