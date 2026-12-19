import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data.dart';
import '../../core/external.dart';
import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/icons.dart';
import '../../core/permissions.dart';
import '../../core/theme.dart';
import '../../widgets/basics.dart';
import '../../widgets/fields.dart';
import '../../widgets/page.dart';
import '../../widgets/states.dart';
import 'team_data.dart';

class TeamScreen extends ConsumerWidget {
  const TeamScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final invitations = ref.watch(invitationsProvider).value ?? const <Invitation>[];
    final open = [
      for (final invite in invitations)
        if (invite.status == InviteStatus.pending || invite.status == InviteStatus.expired) invite,
    ];
    return AppPage(
      title: l('Team', 'الفريق'),
      onRefresh: () => Future.wait([
        ref.refresh(invitationsProvider.future),
        ref.refresh(membersProvider.future),
      ]),
      fab: AddButton(
        l('Invite', 'دعوة'),
        icon: AppIcons.userPlus,
        onPressed: () => showAppSheet<void>(
          context,
          title: l('Invite to the team', 'دعوة عضو للفريق'),
          builder: (_) => const _InviteForm(),
        ),
      ),
      children: [
        AsyncView(
          value: ref.watch(membersProvider),
          onRetry: () => ref.invalidate(membersProvider),
          builder: (members) => RowGroup(
            children: [
              for (final member in members)
                LinkRow(
                  leading: Avatar(member.label(l), size: 40),
                  title: member.label(l),
                  subtitle: [member.roles(l), ?member.specialty].join('  ·  '),
                  trailing: member.active ? null : Pill(l('Switched off', 'موقوف')),
                  onTap: () => context.push('/more/team/${member.id}', extra: member),
                ),
            ],
          ),
        ),
        if (open.isNotEmpty) ...[
          SectionHeader(l('Invitations', 'الدعوات'), count: open.length),
          RowGroup(
            children: [for (final invite in open) _InvitationRow(invite)],
          ),
        ],
      ],
    );
  }
}

class _InvitationRow extends ConsumerWidget {
  const _InvitationRow(this.invite);

  final Invitation invite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final expired = invite.status == InviteStatus.expired;
    final api = ref.read(teamApiProvider);
    return LinkRow(
      icon: AppIcons.envelopeSimple,
      title: invite.name ?? invite.email,
      subtitle: [
        if (invite.name != null) invite.email,
        roleLabel(l, invite.role),
        if (!expired && invite.expiresAt != null)
          l('open until ${l.dayShort(toCairo(invite.expiresAt!))}',
              'صالحة حتى ${l.dayShort(toCairo(invite.expiresAt!))}'),
      ].join('  ·  '),
      trailing: expired ? Pill(l('Expired', 'منتهية'), tone: Tone.warning) : null,
      onTap: () => showAppSheet<void>(
        context,
        title: invite.name ?? invite.email,
        subtitle: invite.email,
        builder: (sheet) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppButton(
              l('Send the email again', 'إعادة إرسال البريد'),
              icon: AppIcons.paperPlaneTilt,
              onPressed: () async {
                Navigator.of(sheet).pop();
                final sure = await confirm(
                  context,
                  title: l('Send the invitation again?', 'إعادة إرسال الدعوة؟'),
                  message: l('A new email goes to ${invite.email}. The old link stops working.',
                      'سيصل بريد جديد إلى ${invite.email}، ويتوقف الرابط القديم.'),
                  action: l('Send', 'إرسال'),
                );
                if (!sure || !context.mounted) return;
                await runAction(
                  context,
                  ref,
                  () => api.resendInvitation(invite.id),
                  changes: const [Topic.team],
                  done: l('Invitation sent', 'تم إرسال الدعوة'),
                );
              },
            ),
            const SizedBox(height: Gap.sm),
            AppButton(
              l('Cancel the invitation', 'إلغاء الدعوة'),
              kind: ButtonKind.secondary,
              onPressed: () async {
                Navigator.of(sheet).pop();
                await runAction(
                  context,
                  ref,
                  () => api.revokeInvitation(invite.id),
                  changes: const [Topic.team],
                  done: l('Invitation cancelled', 'تم إلغاء الدعوة'),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _InviteForm extends ConsumerStatefulWidget {
  const _InviteForm();

  @override
  ConsumerState<_InviteForm> createState() => _InviteFormState();
}

class _InviteFormState extends ConsumerState<_InviteForm> with Submitting {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  Role _role = Role.doctor;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    final l = context.l;
    final messenger = ScaffoldMessenger.of(context);
    final email = _email.text.trim().toLowerCase();
    final sure = await confirm(
      context,
      title: l('Send the invitation?', 'إرسال الدعوة؟'),
      message: l('An email with a sign-up link goes to $email.',
          'سيصل بريد برابط التسجيل إلى $email.'),
      action: l('Send', 'إرسال'),
    );
    if (!sure || !mounted) return;
    final ok = await submit(
      () => ref.read(teamApiProvider).invite(name: _name.text.trim(), email: email, role: _role),
      changes: const [Topic.team],
    );
    if (!ok || !mounted) return;
    Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(content: Text(l('Invitation sent', 'تم إرسال الدعوة'))));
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
          AppField(label: l('Full name', 'الاسم بالكامل'), controller: _name, maxLength: 100),
          AppField(
            label: l('Email', 'البريد الإلكتروني'),
            controller: _email,
            kind: FieldKind.email,
            maxLength: 254,
            validator: (value) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)
                ? null
                : l('Enter a valid email', 'أدخل بريدًا إلكترونيًا صحيحًا'),
          ),
          FieldLabel(
            l('Joins as', 'ينضم بصفة'),
            child: ChoiceRow(
              options: {
                Role.doctor: roleLabel(l, Role.doctor),
                Role.receptionist: roleLabel(l, Role.receptionist),
              },
              value: _role,
              onChanged: (role) => setState(() => _role = role),
            ),
          ),
          AppButton(l('Send invitation', 'إرسال الدعوة'), busy: busy, onPressed: _send),
        ],
      ),
    );
  }
}

class MemberScreen extends ConsumerWidget {
  const MemberScreen(this.memberId, {this.initial, super.key});

  final String memberId;
  final Member? initial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final members = ref.watch(membersProvider);
    final member =
        members.value?.where((item) => item.id == memberId).firstOrNull ?? initial;
    if (member == null) {
      return AppPage(
        title: l('Team member', 'عضو الفريق'),
        children: [
          AsyncView(
            value: members,
            onRetry: () => ref.invalidate(membersProvider),
            builder: (_) => EmptyState(
              icon: AppIcons.user,
              title: l('This person is no longer on the team', 'لم يعد هذا الشخص ضمن الفريق'),
            ),
          ),
        ],
      );
    }
    final practises = member.role == Role.doctor || member.secondaryRoles.contains(Role.doctor);
    return AppPage(
      title: member.label(l),
      subtitle: member.roles(l),
      onRefresh: () => Future.wait([
        ref.refresh(memberDaysOffProvider(memberId).future),
        ref.refresh(membersProvider.future),
      ]),
      children: [
        AppCard(
          child: Column(
            children: [
              if (member.specialty != null)
                DetailRow(l('Specialty', 'التخصص'), member.specialty!),
              if (member.phone != null) DetailRow(l.phone, member.phone!, ltr: true),
              if (member.email != null)
                DetailRow(l('Email', 'البريد الإلكتروني'), member.email!, ltr: true),
              if (!member.active) DetailRow(l('Account', 'الحساب'), l('Switched off', 'موقوف')),
            ],
          ),
        ),
        if (member.phone != null) ...[
          const SizedBox(height: Gap.md),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  l('Call', 'اتصال'),
                  icon: AppIcons.phone,
                  kind: ButtonKind.secondary,
                  small: true,
                  onPressed: () => openExternal(context, phoneUri(member.phone!)),
                ),
              ),
              const SizedBox(width: Gap.md),
              Expanded(
                child: AppButton(
                  l('WhatsApp', 'واتساب'),
                  icon: AppIcons.whatsappLogo,
                  kind: ButtonKind.secondary,
                  small: true,
                  onPressed: () => openExternal(context, whatsAppUri(member.phone!)),
                ),
              ),
            ],
          ),
        ],
        if (member.role != Role.manager) ...[
          SectionHeader(l('Access', 'الصلاحيات')),
          _Access(member),
        ],
        if (practises) ...[
          SectionHeader(
            l('Days off', 'الإجازات'),
            action: l('Block days', 'إضافة إجازة'),
            onAction: () => showDaysForm(
              context,
              title: l('Block days for ${member.label(l)}', 'إجازة لـ ${member.label(l)}'),
              save: (start, end, reason) =>
                  ref.read(teamApiProvider).blockDays(member.id, start, end, reason),
            ),
          ),
          _DaysOff(member.id),
        ],
      ],
    );
  }
}

/// Extra roles and permissions. Only the clinic's owner may change them; the
/// server says no to anyone else.
class _Access extends ConsumerStatefulWidget {
  const _Access(this.member);

  final Member member;

  @override
  ConsumerState<_Access> createState() => _AccessState();
}

class _AccessState extends ConsumerState<_Access> with Submitting {
  late Set<Role> _roles = {...widget.member.secondaryRoles};
  late Set<Permission>? _custom = widget.member.permissionKeys == null
      ? null
      : {for (final key in widget.member.permissionKeys!) ?Permission.fromKey(key)};
  bool _editing = false;

  Role get _primary => widget.member.role ?? Role.receptionist;

  Set<Permission> get _standard => {
        ...rolePermissions[_primary]!,
        for (final role in _roles)
          if (role != Role.manager) ...rolePermissions[role]!,
      }..remove(Permission.manageStaff);

  Future<void> _save() async {
    final custom = _custom;
    final ok = await submit(
      () => ref.read(teamApiProvider).setAccess(
            widget.member.id,
            _roles,
            custom == null ? null : [for (final permission in custom) permission.key],
          ),
      changes: const [Topic.team],
    );
    if (ok && mounted) setState(() => _editing = false);
  }

  void _toggleRole(Role role, bool on) => setState(() {
        on ? _roles.add(role) : _roles.remove(role);
        // An administrator needs a written list of what they may do.
        if (role == Role.manager && on) _custom ??= _standard;
      });

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final granted = _custom ?? _standard;
    final extras = [
      if (_primary != Role.doctor) Role.doctor,
      if (_primary != Role.receptionist) Role.receptionist,
      if (_primary == Role.doctor) Role.manager,
    ];
    if (!_editing) {
      return AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _custom == null
                  ? l('Standard access for the role', 'صلاحيات الدور الافتراضية')
                  : l('Chosen by the owner', 'محددة من المالك'),
              style: context.text.labelMedium,
            ),
            const SizedBox(height: Gap.sm),
            Wrap(
              spacing: Gap.sm,
              runSpacing: Gap.sm,
              children: [
                for (final permission in Permission.values)
                  if (granted.contains(permission)) Pill(permissionLabel(l, permission)),
              ],
            ),
            const SizedBox(height: Gap.md),
            AppButton(
              l('Change access', 'تعديل الصلاحيات'),
              kind: ButtonKind.secondary,
              small: true,
              onPressed: () => setState(() => _editing = true),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        submitNotice,
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final role in extras)
                SwitchRow(
                  title: switch (role) {
                    Role.manager => l('Administrator', 'مسؤول'),
                    Role.doctor => l('Also sees patients', 'يكشف على المرضى أيضًا'),
                    Role.receptionist => l('Also works at reception', 'يعمل في الاستقبال أيضًا'),
                  },
                  value: _roles.contains(role),
                  onChanged: (on) => _toggleRole(role, on),
                ),
              const Divider(),
              SwitchRow(
                title: l('Standard access for the role', 'صلاحيات الدور الافتراضية'),
                subtitle: _roles.contains(Role.manager)
                    ? l('An administrator needs a chosen list', 'المسؤول يحتاج قائمة محددة')
                    : null,
                value: _custom == null,
                onChanged: _roles.contains(Role.manager)
                    ? null
                    : (on) => setState(() => _custom = on ? null : _standard),
              ),
            ],
          ),
        ),
        if (_custom != null) ...[
          const SizedBox(height: Gap.md),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final permission in Permission.values)
                  if (permission != Permission.manageStaff)
                    CheckboxListTile(
                      value: _custom!.contains(permission),
                      title: Text(permissionLabel(l, permission), style: context.text.bodyMedium),
                      controlAffinity: ListTileControlAffinity.leading,
                      onChanged: (on) => setState(() {
                        on == true ? _custom!.add(permission) : _custom!.remove(permission);
                      }),
                    ),
              ],
            ),
          ),
        ],
        const SizedBox(height: Gap.md),
        Notice(l('Only the clinic owner can change access.', 'تعديل الصلاحيات متاح لمالك العيادة فقط.')),
        const SizedBox(height: Gap.md),
        Row(
          children: [
            Expanded(
              child: AppButton(
                l.cancel,
                kind: ButtonKind.secondary,
                onPressed: () => setState(() {
                  _editing = false;
                  submitError = null;
                  _roles = {...widget.member.secondaryRoles};
                  _custom = widget.member.permissionKeys == null
                      ? null
                      : {for (final key in widget.member.permissionKeys!) ?Permission.fromKey(key)};
                }),
              ),
            ),
            const SizedBox(width: Gap.md),
            Expanded(child: AppButton(l.save, busy: busy, onPressed: _save)),
          ],
        ),
      ],
    );
  }
}

class _DaysOff extends ConsumerWidget {
  const _DaysOff(this.memberId);

  final String memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final api = ref.read(teamApiProvider);
    return AsyncView(
      value: ref.watch(memberDaysOffProvider(memberId)),
      onRetry: () => ref.invalidate(memberDaysOffProvider(memberId)),
      loading: const LoadingRows(count: 2, height: 56),
      builder: (days) {
        final today = cairoToday();
        final blocked = [
          for (final day in days.blocked)
            if (day.end.compareTo(today) >= 0) day,
        ];
        if (days.pending.isEmpty && blocked.isEmpty) {
          return EmptyState(
            compact: true,
            icon: AppIcons.calendarBlank,
            title: l('No days off coming up', 'لا توجد إجازات قادمة'),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final day in days.pending)
              Padding(
                padding: const EdgeInsets.only(bottom: Gap.md),
                child: AppCard(
                  color: AppColors.warningTint,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(l('Asked for time off', 'طلب إجازة'), style: context.text.labelMedium),
                      Text(rangeLabel(l, day.start, day.end), style: context.text.titleMedium),
                      if (day.reason != null) TypedText(day.reason!, style: context.text.bodyMedium),
                      const SizedBox(height: Gap.md),
                      Row(
                        children: [
                          Expanded(
                            child: AppButton(
                              l('Decline', 'رفض'),
                              kind: ButtonKind.secondary,
                              small: true,
                              onPressed: () => runAction(
                                context,
                                ref,
                                () => api.answerDayOff(memberId, day.id, approve: false),
                                changes: const [Topic.timeOff],
                              ),
                            ),
                          ),
                          const SizedBox(width: Gap.md),
                          Expanded(
                            child: AppButton(
                              l('Approve', 'موافقة'),
                              small: true,
                              onPressed: () => runAction(
                                context,
                                ref,
                                () => api.answerDayOff(memberId, day.id, approve: true),
                                changes: const [Topic.timeOff, Topic.appointments],
                                done: l('Days off approved', 'تمت الموافقة على الإجازة'),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            if (blocked.isNotEmpty)
              RowGroup(
                children: [
                  for (final day in blocked)
                    LinkRow(
                      title: rangeLabel(l, day.start, day.end),
                      subtitle: day.reason,
                      trailing: IconButton(
                        tooltip: l('Remove', 'إزالة'),
                        icon: const Icon(AppIcons.x, size: 18, color: AppColors.muted),
                        onPressed: () async {
                          final sure = await confirm(
                            context,
                            title: l('Remove these days off?', 'إزالة هذه الإجازة؟'),
                            message: l('Patients can book these days again.',
                                'سيتمكن المرضى من الحجز في هذه الأيام مجددًا.'),
                            action: l('Remove', 'إزالة'),
                          );
                          if (sure && context.mounted) {
                            await runAction(
                              context,
                              ref,
                              () => api.removeDayOff(memberId, day.id),
                              changes: const [Topic.timeOff, Topic.appointments],
                            );
                          }
                        },
                      ),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}

/// "12 Nov" or "12 to 15 Nov 2026".
String rangeLabel(L10n l, String start, String end) {
  final from = parseDay(start);
  final to = parseDay(end);
  if (from == null) return '';
  if (to == null || to == from) return l.day(from);
  return l('${l.day(from)} to ${l.day(to)}', 'من ${l.day(from)} إلى ${l.day(to)}');
}

Future<void> showDaysForm(
  BuildContext context, {
  required String title,
  required Future<void> Function(String start, String end, String reason) save,
}) =>
    showAppSheet<void>(context, title: title, builder: (_) => _DaysForm(save));

class _DaysForm extends ConsumerStatefulWidget {
  const _DaysForm(this.save);

  final Future<void> Function(String start, String end, String reason) save;

  @override
  ConsumerState<_DaysForm> createState() => _DaysFormState();
}

class _DaysFormState extends ConsumerState<_DaysForm> with Submitting {
  final _form = GlobalKey<FormState>();
  final _reason = TextEditingController();
  late DateTime _start = dateOnly(cairoNow());
  late DateTime _end = _start;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final ok = await submit(
      () => widget.save(isoDay(_start), isoDay(_end), _reason.text.trim()),
      changes: const [Topic.timeOff, Topic.appointments],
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
          DateField(
            label: l('First day', 'أول يوم'),
            value: _start,
            first: dateOnly(cairoNow()),
            onChanged: (day) => setState(() {
              _start = day;
              if (_end.isBefore(day)) _end = day;
            }),
          ),
          DateField(
            label: l('Last day', 'آخر يوم'),
            value: _end,
            first: _start,
            onChanged: (day) => setState(() => _end = day),
          ),
          AppField(
            label: l.reason,
            controller: _reason,
            hint: l('Travel, conference, family', 'سفر، مؤتمر، ظروف عائلية'),
            maxLength: 500,
            action: TextInputAction.done,
          ),
          AppButton(l.save, busy: busy, onPressed: _save),
        ],
      ),
    );
  }
}
