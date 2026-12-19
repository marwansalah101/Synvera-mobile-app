import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/i18n.dart';
import '../../core/icons.dart';
import '../../core/theme.dart';
import '../../widgets/basics.dart';
import '../../widgets/page.dart';
import '../../widgets/states.dart';
import 'team_data.dart';
import 'team_screens.dart';

/// A doctor's own requests for days off, and a way to ask for more.
class TimeOffScreen extends ConsumerWidget {
  const TimeOffScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    return AppPage(
      title: l('My time off', 'إجازاتي'),
      onRefresh: () => ref.refresh(myTimeOffProvider.future),
      fab: AddButton(
        l('Ask for time off', 'طلب إجازة'),
        icon: AppIcons.calendarPlus,
        onPressed: () => showDaysForm(
          context,
          title: l('Ask for time off', 'طلب إجازة'),
          save: (start, end, reason) => ref.read(teamApiProvider).askTimeOff(start, end, reason),
        ),
      ),
      children: [
        Notice(l('The clinic owner approves each request. Until then, patients can still book you.',
            'يوافق مالك العيادة على كل طلب. حتى ذلك الحين يمكن للمرضى الحجز معك.')),
        const SizedBox(height: Gap.lg),
        AsyncView(
          value: ref.watch(myTimeOffProvider),
          onRetry: () => ref.invalidate(myTimeOffProvider),
          builder: (requests) => requests.isEmpty
              ? EmptyState(
                  icon: AppIcons.calendarBlank,
                  title: l('No time off yet', 'لا توجد إجازات بعد'),
                )
              : RowGroup(
                  children: [
                    for (final day in requests)
                      LinkRow(
                        title: rangeLabel(l, day.start, day.end),
                        subtitle: day.reason,
                        trailing: switch (day.status) {
                          'approved' => Pill(l('Approved', 'موافق عليها'), tone: Tone.success),
                          'rejected' => Pill(l('Declined', 'مرفوضة')),
                          _ => Pill(l('Waiting', 'قيد الانتظار'), tone: Tone.warning),
                        },
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
