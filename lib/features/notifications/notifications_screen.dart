import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data.dart';
import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/icons.dart';
import '../../core/theme.dart';
import '../../widgets/basics.dart';
import '../../widgets/page.dart';
import '../../widgets/states.dart';
import 'notifications_data.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  static const _topics = [Topic.notifications];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final api = ref.watch(notificationsApiProvider);
    final value = ref.watch(notificationsProvider);
    final items = value.value?.items ?? const [];
    return AutoRefresh(
      topics: _topics,
      child: AppPage(
        title: l('Notifications', 'الإشعارات'),
        onRefresh: () => ref.refresh(notificationsProvider.future),
        actions: [
          if ((value.value?.unread ?? 0) > 0)
            TopBarAction(
              icon: AppIcons.listChecks,
              tooltip: l('Mark all as read', 'تحديد الكل كمقروء'),
              onPressed: () => runAction(context, ref, api.markAllRead, changes: _topics),
            ),
          if (items.isNotEmpty)
            TopBarAction(
              icon: AppIcons.trash,
              tooltip: l('Clear all', 'مسح الكل'),
              onPressed: () async {
                final sure = await confirm(
                  context,
                  title: l('Clear all notifications?', 'مسح كل الإشعارات؟'),
                  message: l('They will not come back. Patient records are not affected.',
                      'لن تظهر مرة أخرى. سجلات المرضى لا تتأثر.'),
                  action: l('Clear all', 'مسح الكل'),
                );
                if (sure && context.mounted) {
                  await runAction(context, ref, api.clearAll, changes: _topics);
                }
              },
            ),
        ],
        children: [
          AsyncView(
            value: value,
            onRetry: () => ref.invalidate(notificationsProvider),
            builder: (data) => data.items.isEmpty
                ? EmptyState(
                    icon: AppIcons.bell,
                    title: l('No notifications', 'لا توجد إشعارات'),
                    message: l('Bookings, low stock and refund requests appear here.',
                        'تظهر هنا الحجوزات ونقص المخزون وطلبات الاسترداد.'),
                  )
                : Column(
                    children: [
                      for (final item in data.items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: Gap.sm),
                          child: _NotificationTile(item, key: ValueKey(item.id)),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _NotificationTile extends ConsumerWidget {
  const _NotificationTile(this.item, {super.key});

  final AppNotification item;

  IconData get _icon => switch (item.type) {
        'appointment' => AppIcons.calendarBlank,
        'inventory' || 'low_stock' || 'expiry' => AppIcons.package,
        'refund_request' || 'billing' || 'payment' => AppIcons.receipt,
        'whatsapp' => AppIcons.whatsappLogo,
        _ => AppIcons.bell,
      };

  String? get _target {
    if (item.patientId != null) return '/patient/${item.patientId}';
    if (item.itemId != null) return '/inventory/item/${item.itemId}';
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final api = ref.watch(notificationsApiProvider);
    final target = _target;
    return Dismissible(
      key: ValueKey(item.id),
      confirmDismiss: (_) => runAction(
        context,
        ref,
        () => api.clear(item.id),
        changes: const [Topic.notifications],
      ),
      background: Container(
        alignment: AlignmentDirectional.centerStart,
        padding: const EdgeInsets.symmetric(horizontal: Gap.lg),
        child: Text(l('Clear', 'مسح'), style: context.text.titleSmall!.tint(AppColors.muted)),
      ),
      child: AppCard(
        color: item.read ? AppColors.surface : AppColors.accentTint,
        padding: const EdgeInsets.all(14),
        onTap: () {
          if (!item.read) {
            runAction(
              context,
              ref,
              () => api.markRead(item.id),
              changes: const [Topic.notifications],
            );
          }
          if (target != null) context.push(target);
        },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(_icon, size: 20, color: item.urgent ? AppColors.warning : AppColors.navy),
            const SizedBox(width: Gap.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.title, style: context.text.titleSmall),
                  if (item.message != null) TypedText(item.message!, style: context.text.bodySmall),
                  const SizedBox(height: 2),
                  Text(l.ago(item.createdAt), style: context.text.labelMedium!.tab),
                ],
              ),
            ),
            if (target != null)
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(AppIcons.caretRight, size: 16, color: AppColors.muted),
              ),
          ],
        ),
      ),
    );
  }
}
