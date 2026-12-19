import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../../core/data.dart';
import '../../core/external.dart';
import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/icons.dart';
import '../../core/json.dart';
import '../../core/session/session.dart';
import '../../core/theme.dart';
import '../../widgets/basics.dart';
import '../../widgets/fields.dart';
import '../../widgets/page.dart';
import '../../widgets/states.dart';

class WhatsAppApi {
  const WhatsAppApi(this._api);

  final ApiClient _api;

  Future<Json> status() async => asJson(await _api.get('/api/WhatsApp/status')) ?? const {};

  Future<Json> summary() async => asJson(await _api.get('/api/WhatsApp/summary')) ?? const {};

  Future<List<Json>> needsReply() async =>
      asJson(await _api.get('/api/WhatsApp/human-replies'))?.rows('conversations') ?? const [];

  Future<void> markHandled(String conversationId) =>
      _api.patch('/api/WhatsApp/human-replies/$conversationId', {'resolved': true});

  Future<List<Json>> messages({required bool failedOnly}) async =>
      asJson(await _api.get('/api/WhatsApp/messages', query: {
        'status': failedOnly ? 'failed' : null,
        'limit': 30,
      }))?.rows('messages') ??
      const [];
}

final _whatsAppApiProvider = Provider.autoDispose((ref) => WhatsAppApi(ref.watch(apiProvider)));

final _statusProvider = FutureProvider.autoDispose((ref) {
  ref.dependsOn([Topic.whatsApp]);
  return ref.watch(_whatsAppApiProvider).status();
});

final _summaryProvider = FutureProvider.autoDispose((ref) {
  ref.dependsOn([Topic.whatsApp]);
  return ref.watch(_whatsAppApiProvider).summary();
});

final _needsReplyProvider = FutureProvider.autoDispose((ref) {
  ref.dependsOn([Topic.whatsApp]);
  return ref.watch(_whatsAppApiProvider).needsReply();
});

final _messagesProvider = FutureProvider.autoDispose.family<List<Json>, bool>((ref, failedOnly) {
  ref.dependsOn([Topic.whatsApp]);
  return ref.watch(_whatsAppApiProvider).messages(failedOnly: failedOnly);
});

String _messageType(L10n l, String? type) => switch (type) {
      'prescription' => l('Prescription', 'روشتة'),
      'reminder' => l('Reminder', 'تذكير'),
      'receipt' => l('Receipt', 'إيصال'),
      'confirmation' => l('Booking confirmed', 'تأكيد حجز'),
      'cancellation' => l('Booking cancelled', 'إلغاء حجز'),
      'reschedule' => l('Booking moved', 'تغيير موعد'),
      'followup' => l('Follow-up', 'متابعة'),
      _ => l('Message', 'رسالة'),
    };

/// Patients waiting for a person to answer on WhatsApp, and what Synvera sent.
/// Replies are written in WhatsApp itself; the API has no way to send one.
class WhatsAppScreen extends ConsumerStatefulWidget {
  const WhatsAppScreen({super.key});

  @override
  ConsumerState<WhatsAppScreen> createState() => _WhatsAppScreenState();
}

class _WhatsAppScreenState extends ConsumerState<WhatsAppScreen> {
  bool _failedOnly = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final status = ref.watch(_statusProvider).value;
    final summary = ref.watch(_summaryProvider).value;
    final connected = status?.flag('connected');
    return AutoRefresh(
      topics: const [Topic.whatsApp],
      child: AppPage(
        title: l('WhatsApp', 'واتساب'),
        onRefresh: () async => ref.changed(const [Topic.whatsApp]),
        children: [
          if (connected == false)
            Padding(
              padding: const EdgeInsets.only(bottom: Gap.lg),
              child: Notice(
                l('The Synvera agent is off, so patients’ messages are not answered. Turn it on from Synvera on the web.',
                    'مساعد سينفيرا متوقف، لذلك لا يتم الرد على رسائل المرضى. شغّله من موقع سينفيرا.'),
                tone: Tone.warning,
                action: l('Open Synvera on the web', 'فتح موقع سينفيرا'),
                onAction: () => openExternal(context, webUri('/whatsapp')),
              ),
            ),
          if (summary != null)
            TileGrid(
              children: [
                StatTile(
                  label: l('Need a person', 'تحتاج ردًا'),
                  value: formatNumber(summary.number('humanReplyNeeded')),
                  icon: AppIcons.chatCircleText,
                  tone: Tone.warning,
                ),
                StatTile(
                  label: l('Not delivered', 'لم تصل'),
                  value: formatNumber(summary.number('failedMessages')),
                  icon: AppIcons.warningCircle,
                  note: l('of ${formatNumber(summary.number('totalMessages'))} sent',
                      'من ${formatNumber(summary.number('totalMessages'))} رسالة'),
                ),
              ],
            ),
          SectionHeader(l('Waiting for a reply', 'في انتظار الرد')),
          AsyncView(
            value: ref.watch(_needsReplyProvider),
            onRetry: () => ref.invalidate(_needsReplyProvider),
            loading: const LoadingRows(count: 2),
            builder: (rows) => rows.isEmpty
                ? EmptyState(
                    compact: true,
                    icon: AppIcons.checkCircle,
                    title: l('No one is waiting', 'لا أحد في الانتظار'),
                  )
                : Column(children: [for (final row in rows) _Waiting(row)]),
          ),
          SectionHeader(l('Sent by Synvera', 'رسائل سينفيرا')),
          FilterBar<bool>(
            options: {false: l.all, true: l('Not delivered', 'لم تصل')},
            value: _failedOnly,
            onChanged: (value) => setState(() => _failedOnly = value),
          ),
          const SizedBox(height: Gap.md),
          AsyncView(
            value: ref.watch(_messagesProvider(_failedOnly)),
            onRetry: () => ref.invalidate(_messagesProvider(_failedOnly)),
            builder: (rows) => rows.isEmpty
                ? EmptyState(
                    compact: true,
                    icon: AppIcons.whatsappLogo,
                    title: _failedOnly
                        ? l('Every message was delivered', 'وصلت كل الرسائل')
                        : l('No messages yet', 'لا توجد رسائل بعد'),
                  )
                : RowGroup(
                    children: [
                      for (final row in rows)
                        LinkRow(
                          title: row.str('patientName') ?? row.text('phone'),
                          subtitle: [
                            '${_messageType(l, row.str('type'))}  ·  ${l.ago(row.time('sentAt'))}',
                            if (row.str('status') == 'failed' && row.str('errorReason') != null)
                              row.str('errorReason')!
                            else if (row.str('preview') != null)
                              row.str('preview')!,
                          ].join('\n'),
                          trailing: row.str('status') == 'failed'
                              ? Pill(l('Not delivered', 'لم تصل'), tone: Tone.danger)
                              : null,
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _Waiting extends ConsumerWidget {
  const _Waiting(this.row);

  final Json row;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final phone = row.str('phone');
    final patientId = row.str('patientId');
    final name = l.name(row.str('patientName'), row.str('patientNameAr'));
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.md),
      child: AppCard(
        onTap: patientId == null ? null : () => context.push('/patient/$patientId'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(name.isEmpty ? phone ?? '' : name, style: context.text.titleSmall),
                ),
                Text(l.ago(row.time('lastMessageAt')), style: context.text.bodySmall!.tab),
              ],
            ),
            if (row.str('reason') != null) TypedText(row.str('reason')!, style: context.text.bodyMedium),
            const SizedBox(height: Gap.md),
            Row(
              children: [
                if (phone != null) ...[
                  Expanded(
                    child: AppButton(
                      l('Reply in WhatsApp', 'الرد في واتساب'),
                      icon: AppIcons.whatsappLogo,
                      small: true,
                      onPressed: () => openExternal(context, whatsAppUri(phone)),
                    ),
                  ),
                  const SizedBox(width: Gap.md),
                ],
                Expanded(
                  child: AppButton(
                    l('Mark answered', 'تم الرد'),
                    kind: ButtonKind.secondary,
                    small: true,
                    onPressed: () => runAction(
                      context,
                      ref,
                      () => ref
                          .read(_whatsAppApiProvider)
                          .markHandled(row.text('conversationId')),
                      changes: const [Topic.whatsApp],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
