import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data.dart';
import '../../core/external.dart';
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
import '../schedule/booking_screens.dart';
import '../schedule/pickers.dart';
import 'plans_data.dart';

class PlansScreen extends ConsumerStatefulWidget {
  const PlansScreen({super.key});

  @override
  ConsumerState<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends ConsumerState<PlansScreen> {
  final _debounce = Debouncer();
  String _search = '';
  String? _status = 'active';

  @override
  void dispose() {
    _debounce.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final api = ref.watch(plansApiProvider);
    return Scaffold(
      appBar: AppTopBar(title: l('Treatment plans', 'خطط العلاج')),
      body: PagedList<TreatmentPlan>(
        queryKey: (_search, _status),
        topics: const [Topic.plans, Topic.appointments],
        load: (page) => api.plans(status: _status, search: _search, page: page),
        header: [
          SearchField(
            hint: l('Patient or plan name', 'اسم المريض أو الخطة'),
            onChanged: (value) => _debounce(() => setState(() => _search = value)),
          ),
          const SizedBox(height: Gap.md),
          FilterBar<String?>(
            options: {
              for (final status in planStatuses) status: planStatusLabel(l, status).$1,
              null: l.all,
            },
            value: _status,
            onChanged: (status) => setState(() => _status = status),
          ),
          const SizedBox(height: Gap.lg),
        ],
        empty: EmptyState(
          icon: AppIcons.clipboardText,
          title: l('No plans here', 'لا توجد خطط هنا'),
          message: l('Doctors start a plan from a patient’s visit.',
              'يبدأ الطبيب الخطة من داخل كشف المريض.'),
        ),
        itemBuilder: (context, plan) => _PlanTile(plan, key: ValueKey(plan.id)),
      ),
    );
  }
}

class _PlanTile extends StatelessWidget {
  const _PlanTile(this.plan, {super.key});

  final TreatmentPlan plan;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final (label, tone) = planStatusLabel(l, plan.status);
    return AppCard(
      onTap: () => context.push('/plan/${plan.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(plan.patient.label(l), style: context.text.titleSmall),
                    Text(
                      [plan.label(l), plan.doctor.label(l)].where((s) => s.isNotEmpty).join('  ·  '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
              ),
              Pill(label, tone: tone),
            ],
          ),
          const SizedBox(height: Gap.md),
          PlanProgress(plan),
        ],
      ),
    );
  }
}

class PlanProgress extends StatelessWidget {
  const PlanProgress(this.plan, {super.key});

  final TreatmentPlan plan;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.all(Radii.pill),
          child: LinearProgressIndicator(
            value: plan.total == 0 ? 0 : plan.done / plan.total,
            minHeight: 6,
            backgroundColor: AppColors.navyTint,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          [
            l('${plan.done} of ${plan.total} sessions', '${plan.done} من ${plan.total} جلسات'),
            if (plan.nextDate != null)
              l('next ${l.dayShortIso(plan.nextDate)}', 'القادمة ${l.dayShortIso(plan.nextDate)}'),
          ].join('  ·  '),
          style: context.text.bodySmall!.tab,
        ),
      ],
    );
  }
}

class PlanScreen extends ConsumerWidget {
  const PlanScreen(this.planId, {super.key});

  final String planId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final provider = planProvider(planId);
    final value = ref.watch(provider);
    final canEdit = ref.watch(viewerProvider).can(Permission.writeNotes);
    return AppPage(
      title: value.value?.plan.label(l) ?? l('Treatment plan', 'خطة علاج'),
      subtitle: value.value?.plan.patient.label(l),
      onRefresh: () => ref.refresh(provider.future),
      actions: [
        if (canEdit && value.value != null)
          TopBarAction(
            icon: AppIcons.pencilSimple,
            tooltip: l.edit,
            onPressed: () => showAppSheet<void>(
              context,
              title: l('Edit the plan', 'تعديل الخطة'),
              builder: (_) => _PlanEditForm(value.requireValue.plan),
            ),
          ),
      ],
      children: [
        AsyncView(
          value: value,
          onRetry: () => ref.invalidate(provider),
          builder: (detail) => _detail(context, ref, detail, canEdit: canEdit),
        ),
      ],
    );
  }

  Widget _detail(BuildContext context, WidgetRef ref, PlanDetail detail, {required bool canEdit}) {
    final l = context.l;
    final plan = detail.plan;
    final (label, tone) = planStatusLabel(l, plan.status);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(alignment: AlignmentDirectional.centerStart, child: Pill(label, tone: tone)),
              const SizedBox(height: Gap.md),
              PlanProgress(plan),
              const Divider(height: Gap.xl),
              DetailRow(l.doctor, plan.doctor.label(l)),
              if (cadenceLabel(l, plan.cadence).isNotEmpty)
                DetailRow(l('How often', 'التكرار'), cadenceLabel(l, plan.cadence)),
              if (plan.instructions != null) ...[
                const SizedBox(height: Gap.sm),
                TypedText(plan.instructions!, style: context.text.bodyMedium),
              ],
            ],
          ),
        ),
        const SizedBox(height: Gap.md),
        RowGroup(
          children: [
            LinkRow(
              icon: AppIcons.identificationCard,
              title: l('Patient file', 'ملف المريض'),
              subtitle: plan.patient.label(l),
              onTap: () => context.push('/patient/${plan.patient.id}'),
            ),
            if (detail.invoiceId != null && ref.watch(viewerProvider).can(Permission.viewBilling))
              LinkRow(
                icon: AppIcons.receipt,
                title: l('Invoice', 'الفاتورة'),
                subtitle: detail.due > 0
                    ? l('${l.money(detail.due)} left to pay', 'متبقي ${l.money(detail.due)}')
                    : l('Paid in full', 'مدفوعة بالكامل'),
                onTap: () => context.push('/invoice/${detail.invoiceId}'),
              ),
          ],
        ),
        SectionHeader(l('Sessions', 'الجلسات'), count: detail.sessions.length),
        RowGroup(
          children: [
            for (final session in detail.sessions)
              _SessionRow(plan: plan, session: session, canEdit: canEdit),
          ],
        ),
      ],
    );
  }
}

class _SessionRow extends ConsumerWidget {
  const _SessionRow({required this.plan, required this.session, required this.canEdit});

  final TreatmentPlan plan;
  final PlanSession session;
  final bool canEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final (label, tone) = sessionStatusLabel(l, session.status);
    final title = l('Session ${session.number}', 'جلسة ${session.number}');
    return LinkRow(
      title: session.name ?? title,
      subtitle: [
        if (session.name != null) title,
        if (session.date != null)
          '${l.dayShortIso(session.date)}${l(', ', '، ')}${l.clock(session.time)}'
        else
          l('No time booked yet', 'لم يُحجز لها موعد بعد'),
      ].join('  ·  '),
      trailing: Pill(label, tone: tone),
      onTap: !canEdit
          ? null
          : () => showAppSheet<void>(
                context,
                title: title,
                builder: (_) => _SessionNameForm(plan.id, session),
              ),
    );
  }
}

class _SessionNameForm extends ConsumerStatefulWidget {
  const _SessionNameForm(this.planId, this.session);

  final String planId;
  final PlanSession session;

  @override
  ConsumerState<_SessionNameForm> createState() => _SessionNameFormState();
}

class _SessionNameFormState extends ConsumerState<_SessionNameForm> with Submitting {
  late final _name = TextEditingController(text: widget.session.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final ok = await submit(
      () => ref.read(plansApiProvider).renameSession(
            widget.planId,
            widget.session.id,
            name.isEmpty ? null : name,
          ),
      changes: const [Topic.plans],
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        submitNotice,
        AppField(
          label: l('What this session is for', 'الهدف من الجلسة'),
          controller: _name,
          hint: l('Cleaning', 'تنظيف'),
          optional: true,
          maxLength: 120,
          action: TextInputAction.done,
        ),
        AppButton(l.save, busy: busy, onPressed: _save),
      ],
    );
  }
}

class _PlanEditForm extends ConsumerStatefulWidget {
  const _PlanEditForm(this.plan);

  final TreatmentPlan plan;

  @override
  ConsumerState<_PlanEditForm> createState() => _PlanEditFormState();
}

class _PlanEditFormState extends ConsumerState<_PlanEditForm> with Submitting {
  late final _name = TextEditingController(text: widget.plan.name);
  late final _instructions = TextEditingController(text: widget.plan.instructions);

  @override
  void dispose() {
    _name.dispose();
    _instructions.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final ok = await submit(
      () => ref.read(plansApiProvider).updatePlan(widget.plan.id, {
        'name': name.isEmpty ? null : name,
        'instructions': _instructions.text.trim(),
      }),
      changes: const [Topic.plans],
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        submitNotice,
        AppField(
          label: l('Name', 'الاسم'),
          controller: _name,
          optional: true,
          maxLength: 120,
        ),
        AppField(
          label: l('Instructions', 'التعليمات'),
          controller: _instructions,
          kind: FieldKind.multiline,
          optional: true,
          maxLength: 2000,
        ),
        AppButton(l.save, busy: busy, onPressed: _save),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Follow-ups
// -----------------------------------------------------------------------------

class FollowUpsScreen extends ConsumerStatefulWidget {
  const FollowUpsScreen({super.key});

  @override
  ConsumerState<FollowUpsScreen> createState() => _FollowUpsScreenState();
}

class _FollowUpsScreenState extends ConsumerState<FollowUpsScreen> {
  String _filter = 'open';

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final api = ref.watch(plansApiProvider);
    return Scaffold(
      appBar: AppTopBar(title: l('Follow-ups', 'المتابعات')),
      body: PagedList<FollowUp>(
        queryKey: _filter,
        topics: const [Topic.followUps],
        load: (page) => _filter == 'overdue'
            ? api.followUps(overdue: true, page: page)
            : api.followUps(status: _filter, page: page),
        header: [
          FilterBar<String>(
            options: {
              'open': l('Open', 'مفتوحة'),
              'overdue': l('Overdue', 'متأخرة'),
              'completed': l('Completed', 'مكتملة'),
              'missed': l('Missed', 'فاتت'),
              'cancelled': l('Cancelled', 'ملغاة'),
            },
            value: _filter,
            onChanged: (value) => setState(() => _filter = value),
          ),
          const SizedBox(height: Gap.lg),
        ],
        empty: EmptyState(
          icon: AppIcons.listChecks,
          title: l('No follow-ups here', 'لا توجد متابعات هنا'),
          message: l('Doctors add a follow-up from a patient’s visit.',
              'يضيف الطبيب المتابعة من داخل كشف المريض.'),
        ),
        itemBuilder: (context, item) => _FollowUpTile(item, key: ValueKey(item.id)),
      ),
    );
  }
}

class _FollowUpTile extends ConsumerWidget {
  const _FollowUpTile(this.item, {super.key});

  final FollowUp item;

  static const _changes = [Topic.followUps];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final (label, tone) = item.status(l, cairoToday());
    final api = ref.watch(plansApiProvider);
    final phone = item.patient.phone;
    return AppCard(
      onTap: () => context.push('/patient/${item.patient.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(item.patient.label(l), style: context.text.titleSmall),
              ),
              const SizedBox(width: Gap.sm),
              Pill(label, tone: tone),
            ],
          ),
          TypedText(item.reason, style: context.text.bodyMedium),
          Text(
            [
              l('Due ${l.dayShortIso(item.dueDate)}', 'مستحقة ${l.dayShortIso(item.dueDate)}'),
              if (item.doctor.label(l).isNotEmpty) item.doctor.label(l),
            ].join('  ·  '),
            style: context.text.bodySmall!.tab,
          ),
          if (item.note != null) TypedText(item.note!, style: context.text.bodySmall),
          if (item.outcomeReason != null)
            TypedText(item.outcomeReason!, style: context.text.bodySmall),
          if (item.isOpen) ...[
            const SizedBox(height: Gap.md),
            Wrap(
              spacing: Gap.sm,
              runSpacing: Gap.sm,
              children: [
                AppButton(
                  l('Done', 'تمت'),
                  icon: AppIcons.check,
                  small: true,
                  expand: false,
                  onPressed: () => runAction(
                    context,
                    ref,
                    () => api.closeFollowUp(item.id, 'completed'),
                    changes: _changes,
                    done: l('Follow-up completed', 'تمت المتابعة'),
                  ),
                ),
                if (phone != null)
                  RoundIconButton(
                    icon: AppIcons.phone,
                    tooltip: l('Call', 'اتصال'),
                    onPressed: () => openExternal(context, phoneUri(phone)),
                  ),
                if (item.needsBooking && item.appointmentId == null)
                  RoundIconButton(
                    icon: AppIcons.calendarPlus,
                    tooltip: l('Book', 'حجز'),
                    onPressed: () => context.push(
                      '/book',
                      extra: BookingDraft(
                        patientId: item.patient.id,
                        patientName: item.patient.label(l),
                        reason: item.reason,
                      ),
                    ),
                  ),
                RoundIconButton(
                  icon: AppIcons.clockCounterClockwise,
                  tooltip: l('Change the date', 'تغيير التاريخ'),
                  onPressed: () async {
                    final day = await pickDay(
                      context,
                      initial: parseDay(item.dueDate),
                      first: dateOnly(cairoNow()),
                    );
                    if (day != null && context.mounted) {
                      await runAction(
                        context,
                        ref,
                        () => api.moveFollowUp(item.id, isoDay(day)),
                        changes: _changes,
                      );
                    }
                  },
                ),
                RoundIconButton(
                  icon: AppIcons.x,
                  tooltip: l('Close without doing it', 'إغلاق بدون تنفيذ'),
                  onPressed: () => showAppSheet<void>(
                    context,
                    title: l('Close this follow-up', 'إغلاق المتابعة'),
                    subtitle: item.patient.label(l),
                    builder: (_) => _CloseForm(item),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CloseForm extends ConsumerStatefulWidget {
  const _CloseForm(this.item);

  final FollowUp item;

  @override
  ConsumerState<_CloseForm> createState() => _CloseFormState();
}

class _CloseFormState extends ConsumerState<_CloseForm> with Submitting {
  final _form = GlobalKey<FormState>();
  final _reason = TextEditingController();
  String _outcome = 'missed';

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final ok = await submit(
      () => ref
          .read(plansApiProvider)
          .closeFollowUp(widget.item.id, _outcome, reason: _reason.text.trim()),
      changes: const [Topic.followUps],
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          submitNotice,
          FieldLabel(
            l('What happened', 'ماذا حدث'),
            child: ChoiceRow<String>(
              options: {
                'missed': l('Patient did not come', 'المريض لم يحضر'),
                'cancelled': l('No longer needed', 'لم تعد مطلوبة'),
              },
              value: _outcome,
              onChanged: (value) => setState(() => _outcome = value),
            ),
          ),
          AppField(
            label: l.reason,
            controller: _reason,
            maxLength: 1000,
            action: TextInputAction.done,
          ),
          AppButton(l('Close follow-up', 'إغلاق المتابعة'), busy: busy, onPressed: _save),
        ],
      ),
    );
  }
}
