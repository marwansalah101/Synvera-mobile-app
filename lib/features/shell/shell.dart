import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/i18n.dart';
import '../../core/icons.dart';
import '../../core/permissions.dart';
import '../../core/session/session.dart';
import '../../core/session/viewer.dart';
import '../../core/theme.dart';

/// The bottom bar's destinations. The order matches the router's branches.
enum AppTab {
  home('/home', AppIcons.house, AppIcons.houseFill),
  schedule('/schedule', AppIcons.calendarBlank, AppIcons.calendarBlankFill),
  patients('/patients', AppIcons.usersThree, AppIcons.usersThreeFill),
  billing('/billing', AppIcons.receipt, AppIcons.receiptFill),
  prescriptions('/prescriptions', AppIcons.pill, AppIcons.pillFill),
  more('/more', AppIcons.dotsThreeCircle, AppIcons.dotsThreeCircleFill);

  const AppTab(this.path, this.icon, this.activeIcon);

  final String path;
  final IconData icon;
  final IconData activeIcon;

  String label(L10n l) => switch (this) {
        home => l('Home', 'الرئيسية'),
        schedule => l('Schedule', 'المواعيد'),
        patients => l('Patients', 'المرضى'),
        billing => l('Billing', 'الفواتير'),
        prescriptions => l('Prescriptions', 'الروشتات'),
        more => l('More', 'المزيد'),
      };
}

/// Doctors work from prescriptions, everyone else from billing. A tab the
/// viewer may not open is left out.
List<AppTab> tabsFor(Viewer viewer) {
  final fourth = viewer.role == Role.doctor && !viewer.can(Permission.viewBilling)
      ? AppTab.prescriptions
      : AppTab.billing;
  return [
    AppTab.home,
    if (viewer.can(Permission.bookAppointments) || viewer.runsQueue) AppTab.schedule,
    if (viewer.can(Permission.viewPatients)) AppTab.patients,
    if (fourth == AppTab.billing && viewer.can(Permission.viewBilling)) AppTab.billing,
    if (fourth == AppTab.prescriptions && viewer.can(Permission.sendPrescriptions))
      AppTab.prescriptions,
    AppTab.more,
  ];
}

class AppShell extends ConsumerWidget {
  const AppShell({required this.shell, super.key});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tabs = tabsFor(ref.watch(viewerProvider));
    final current = AppTab.values[shell.currentIndex];
    return Scaffold(
      body: shell,
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              for (final tab in tabs)
                Expanded(
                  child: _TabButton(
                    tab: tab,
                    selected: tab == current,
                    onTap: () => shell.goBranch(tab.index, initialLocation: tab == current),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({required this.tab, required this.selected, required this.onTap});

  final AppTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.navy : AppColors.muted;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(selected ? tab.activeIcon : tab.icon, color: color, size: 24),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  tab.label(context.l),
                  style: context.text.labelSmall!.tint(color).copyWith(
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
