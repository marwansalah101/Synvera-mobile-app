import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/external.dart';
import '../../core/i18n.dart';
import '../../core/icons.dart';
import '../../core/permissions.dart';
import '../../core/session/locale.dart';
import '../../core/session/session.dart';
import '../../core/session/viewer.dart';
import '../../core/theme.dart';
import '../../widgets/basics.dart';
import '../../widgets/page.dart';
import '../shell/shell.dart';
import '../team/team_data.dart';

/// One destination on the More screen.
typedef _Destination = ({IconData icon, String title, String? subtitle, String path, bool locked});

/// Everything that does not fit in the bottom bar, filtered by what the
/// viewer may open. Features outside the clinic's plan stay listed, locked.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final viewer = ref.watch(viewerProvider);
    final tabs = tabsFor(viewer);

    _Destination go(IconData icon, String title, String path, {String? subtitle, bool locked = false}) =>
        (icon: icon, title: title, subtitle: subtitle, path: path, locked: locked);

    final work = [
      if (!tabs.contains(AppTab.prescriptions) && viewer.can(Permission.sendPrescriptions))
        go(AppIcons.pill, l('Prescriptions', 'الروشتات'), '/more/prescriptions'),
      if (!tabs.contains(AppTab.billing) && viewer.can(Permission.viewBilling))
        go(AppIcons.receipt, l('Billing', 'الفواتير'), '/more/billing'),
      if (viewer.can(Permission.viewPatients)) ...[
        go(AppIcons.listChecks, l('Treatment plans', 'خطط العلاج'), '/more/plans'),
        go(AppIcons.calendarCheck, l('Follow-ups', 'المتابعات'), '/more/follow-ups'),
      ],
      if (viewer.can(Permission.manageInventory))
        go(AppIcons.package, l('Inventory', 'المخزون'), '/inventory'),
      if (viewer.can(Permission.viewBilling))
        go(AppIcons.handCoins, l('Expenses', 'المصروفات'), '/expenses'),
      if (viewer.can(Permission.viewAnalytics))
        go(AppIcons.chartBar, l('Analytics', 'التحليلات'), '/more/analytics'),
    ];

    final clinic = [
      if (viewer.can(Permission.manageStaff))
        go(AppIcons.usersThree, l('Team', 'الفريق'), '/more/team',
            subtitle: l('Staff, invitations and days off', 'الموظفون والدعوات والإجازات')),
      if (viewer.isDoctor) go(AppIcons.calendarX, l('My time off', 'إجازاتي'), '/more/time-off'),
      if (viewer.can(Permission.editSettings))
        go(AppIcons.gearSix, l('Clinic settings', 'إعدادات العيادة'), '/more/settings',
            subtitle: l('Details, prices and stock alerts', 'البيانات والأسعار وتنبيهات المخزون')),
      if (viewer.isAdmin)
        go(AppIcons.whatsappLogo, l('WhatsApp inbox', 'صندوق واتساب'), '/more/whatsapp',
            locked: !viewer.has(PlanFeature.aiAgent)),
      go(AppIcons.sparkle, l('Synvera AI', 'مساعد سينفيرا'), '/more/assistant',
          locked: !viewer.has(PlanFeature.aiAssistant)),
      if (viewer.seesAudit)
        go(AppIcons.shieldCheck, l('Audit log', 'سجل المراجعة'), '/more/audit',
            locked: !viewer.has(PlanFeature.auditLog)),
    ];

    return AppPage(
      title: l('More', 'المزيد'),
      children: [
        _Profile(viewer),
        const SizedBox(height: Gap.xl),
        if (work.isNotEmpty) ...[
          SectionHeader(l('Clinic work', 'العمل اليومي')),
          RowGroup(children: [for (final item in work) _DestinationRow(item)]),
          const SizedBox(height: Gap.xl),
        ],
        SectionHeader(l('Management', 'الإدارة')),
        RowGroup(children: [for (final item in clinic) _DestinationRow(item)]),
        const SizedBox(height: Gap.xl),
        SectionHeader(l('App', 'التطبيق')),
        RowGroup(
          children: [
            LinkRow(
              icon: AppIcons.globe,
              title: l('Language', 'اللغة'),
              // Each language is named in itself, so it can be found by its readers.
              trailing: Text(
                l('العربية', 'English'),
                style: context.text.titleSmall!.tint(AppColors.accent),
              ),
              onTap: ref.read(localeProvider.notifier).toggle,
            ),
            LinkRow(
              icon: AppIcons.envelopeSimple,
              title: l('Help', 'المساعدة'),
              subtitle: l('Email the Synvera team', 'راسل فريق سينفيرا'),
              onTap: () => openExternal(context, supportUri()),
            ),
            LinkRow(
              icon: AppIcons.signOut,
              title: l('Sign out', 'تسجيل الخروج'),
              danger: true,
              onTap: () => _signOut(context, ref),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final l = context.l;
    final sure = await confirm(
      context,
      title: l('Sign out?', 'تسجيل الخروج؟'),
      message: l(
        'You will need your email and password to sign back in.',
        'ستحتاج إلى بريدك وكلمة المرور للدخول مرة أخرى.',
      ),
      action: l('Sign out', 'تسجيل الخروج'),
    );
    if (sure) await ref.read(sessionProvider.notifier).signOut();
  }
}

class _Profile extends StatelessWidget {
  const _Profile(this.viewer);

  final Viewer viewer;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final given = l.name(viewer.name, viewer.nameAr);
    final name = given.isEmpty ? viewer.email ?? '' : given;
    final clinic = l.name(viewer.clinicName, viewer.clinicNameAr);
    final roles = [viewer.role, ...viewer.secondaryRoles.where((role) => role != viewer.role)];
    return AppCard(
      color: AppColors.navy,
      borderColor: AppColors.navy,
      child: Row(
        children: [
          Avatar(name, size: 52, onDark: true),
          const SizedBox(width: Gap.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: context.text.titleMedium!.white),
                const SizedBox(height: 2),
                Text(
                  [for (final role in roles) roleLabel(l, role)].join(' · '),
                  style: context.text.bodySmall!.tint(Colors.white.withValues(alpha: 0.8)),
                ),
                if (clinic.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    [clinic, ?viewer.planName].join(' · '),
                    style: context.text.bodySmall!.tint(Colors.white.withValues(alpha: 0.8)),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DestinationRow extends StatelessWidget {
  const _DestinationRow(this.item);

  final _Destination item;

  @override
  Widget build(BuildContext context) => LinkRow(
        icon: item.icon,
        title: item.title,
        subtitle: item.subtitle,
        locked: item.locked,
        onTap: item.locked ? () => _explainLock(context) : () => context.push(item.path),
      );

  void _explainLock(BuildContext context) => showMessage(
        context,
        context.l(
          "This is not part of the clinic's plan. The clinic owner can change the plan on Synvera on the web.",
          'هذه الميزة ليست ضمن باقة العيادة. يستطيع مالك العيادة تغيير الباقة من سينفيرا على الويب.',
        ),
      );
}
