import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error_text.dart';
import '../../core/i18n.dart';
import '../../core/icons.dart';
import '../../core/json.dart';
import '../../core/session/session.dart';
import '../../core/theme.dart';
import '../../widgets/basics.dart';
import '../../widgets/page.dart';
import '../../widgets/states.dart';
import '../schedule/booking_screens.dart';

class _Message {
  const _Message({required this.mine, required this.text, this.card});

  final bool mine;
  final String text;

  /// A booking Synvera AI prepared, opened in the booking form.
  final Json? card;
}

final _historyProvider = FutureProvider.autoDispose<List<_Message>>((ref) async {
  final rows = asRows(await ref.watch(apiProvider).get('/api/ai/history'));
  return [
    for (final row in rows)
      if (row.str('content') != null)
        _Message(mine: row.str('role') == 'user', text: row.text('content')),
  ];
});

/// Synvera AI answers questions about the clinic and prepares bookings. It
/// only reads; a booking is made by the person, in the booking form.
class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key});

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _sent = <_Message>[];
  bool _waiting = false;
  Object? _error;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _input.text).trim();
    if (text.isEmpty || _waiting) return;
    _input.clear();
    setState(() {
      _sent.add(_Message(mine: true, text: text));
      _waiting = true;
      _error = null;
    });
    _toEnd();
    try {
      final json = asJson(await ref.read(apiProvider).post('/api/ai', {'message': text}));
      if (!mounted) return;
      setState(() {
        _sent.add(_Message(mine: false, text: json?.text('reply') ?? '', card: json?.object('formCard')));
        _waiting = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _waiting = false;
        _error = error;
      });
    }
    _toEnd();
  }

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          unawaited(_scroll.animateTo(
            _scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          ));
        }
      });

  Future<void> _clear() async {
    final l = context.l;
    final sure = await confirm(
      context,
      title: l('Clear this conversation?', 'مسح المحادثة؟'),
      message: l('Synvera AI forgets it. Your clinic data stays as it is.',
          'سينسى مساعد سينفيرا المحادثة، وتبقى بيانات العيادة كما هي.'),
      action: l('Clear', 'مسح'),
    );
    if (!sure || !mounted) return;
    final done = await runAction(context, ref, () => ref.read(apiProvider).delete('/api/ai/history'));
    if (done && mounted) {
      setState(_sent.clear);
      ref.invalidate(_historyProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final history = ref.watch(_historyProvider);
    final messages = [...?history.value, ..._sent];
    return Scaffold(
      appBar: AppTopBar(
        title: l('Synvera AI', 'مساعد سينفيرا'),
        actions: [
          if (messages.isNotEmpty)
            TopBarAction(
              icon: AppIcons.trash,
              tooltip: l('Clear conversation', 'مسح المحادثة'),
              onPressed: _clear,
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: history.isLoading && !history.hasValue
                ? const Padding(padding: EdgeInsets.all(Gap.lg), child: LoadingRows(count: 3))
                : ListView(
                    controller: _scroll,
                    padding: const EdgeInsets.all(Gap.lg),
                    children: [
                      if (messages.isEmpty) _Starters(onPick: _send),
                      for (final message in messages)
                        ContentWidth(child: _Bubble(message)),
                      if (_waiting)
                        ContentWidth(
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Padding(
                              padding: const EdgeInsets.all(Gap.md),
                              child: Text(l('Thinking…', 'جارٍ التفكير…'), style: context.text.bodySmall),
                            ),
                          ),
                        ),
                      if (_error != null)
                        ContentWidth(child: Notice(errorText(l, _error!), tone: Tone.danger)),
                    ],
                  ),
          ),
          BottomBar(
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: 2000,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: InputDecoration(
                      hintText: l('Ask about your clinic', 'اسأل عن عيادتك'),
                      counterText: '',
                    ),
                  ),
                ),
                const SizedBox(width: Gap.sm),
                RoundIconButton(
                  icon: AppIcons.paperPlaneTilt,
                  tooltip: l('Send', 'إرسال'),
                  color: AppColors.surface,
                  background: AppColors.navy,
                  onPressed: _waiting ? null : _send,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Starters extends StatelessWidget {
  const _Starters({required this.onPick});

  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final questions = [
      l('How many patients are booked today?', 'كم مريض محجوز اليوم؟'),
      l('Who still owes money?', 'من عليه مبالغ متأخرة؟'),
      l('What is running low in stock?', 'ما الأصناف التي قاربت على النفاد؟'),
      l('Book a follow-up for tomorrow', 'احجز متابعة غدًا'),
    ];
    return ContentWidth(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const EmptyState(
            icon: AppIcons.sparkle,
            title: 'Synvera AI',
            compact: true,
          ),
          for (final question in questions)
            Padding(
              padding: const EdgeInsets.only(bottom: Gap.sm),
              child: AppCard(
                padding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: 14),
                onTap: () => onPick(question),
                child: Text(question, style: context.text.bodyMedium),
              ),
            ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.message);

  final _Message message;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final mine = message.mine;
    final card = message.card;
    return Align(
      alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.8),
        child: Container(
          margin: const EdgeInsets.only(bottom: Gap.sm),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: mine ? AppColors.navy : AppColors.surface,
            border: mine ? null : Border.all(color: AppColors.border),
            borderRadius: const BorderRadius.all(Radii.lg),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectableText(
                message.text,
                textDirection: typedDirection(message.text),
                textAlign: screenAlign(context, TextAlign.start),
                style: context.text.bodyMedium!.tint(mine ? AppColors.surface : AppColors.ink),
              ),
              if (card != null) ...[
                const SizedBox(height: Gap.sm),
                AppButton(
                  card.str('type') == 'book-new'
                      ? l('Add the patient, then book', 'إضافة المريض ثم الحجز')
                      : l('Open the booking form', 'فتح نموذج الحجز'),
                  icon: AppIcons.calendarPlus,
                  small: true,
                  expand: false,
                  onPressed: () => card.str('type') == 'book-new'
                      ? context.push('/patients/new')
                      : context.push(
                          '/book',
                          extra: BookingDraft(
                            date: card.str('presetDate'),
                            time: card.str('presetTime'),
                            reason: card.str('presetReason'),
                          ),
                        ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
