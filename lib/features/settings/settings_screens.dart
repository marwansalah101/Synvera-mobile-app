import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data.dart';
import '../../core/external.dart';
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
import '../billing/billing_widgets.dart';
import '../consult/consult_data.dart';
import 'settings_data.dart';

/// The clinic's own settings, for those allowed to change them.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final viewer = ref.watch(viewerProvider);
    final edits = viewer.can(Permission.editSettings);
    return AppPage(
      title: l('Clinic settings', 'إعدادات العيادة'),
      onRefresh: () => Future.wait([
        ref.refresh(clinicDetailsProvider.future),
        ref.refresh(subscriptionProvider.future),
      ]),
      children: [
        AsyncView(
          value: ref.watch(clinicDetailsProvider),
          onRetry: () => ref.invalidate(clinicDetailsProvider),
          loading: const LoadingRows(count: 1, height: 150),
          builder: (clinic) => AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l.name(clinic.name, clinic.nameAr), style: context.text.titleLarge),
                if (clinic.specialty != null) Text(clinic.specialty!, style: context.text.bodySmall),
                const Divider(height: Gap.xl),
                DetailRow(l('Address', 'العنوان'), clinic.address ?? l('Not set', 'غير محدد')),
                DetailRow(l.phone, clinic.phone ?? l('Not set', 'غير محدد'), ltr: clinic.phone != null),
                if (edits) ...[
                  const SizedBox(height: Gap.md),
                  AppButton(
                    l('Edit details', 'تعديل البيانات'),
                    icon: AppIcons.pencilSimple,
                    kind: ButtonKind.secondary,
                    small: true,
                    onPressed: () => showAppSheet<void>(
                      context,
                      title: l('Clinic details', 'بيانات العيادة'),
                      builder: (_) => _ClinicForm(clinic),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: Gap.lg),
        RowGroup(
          children: [
            LinkRow(
              icon: AppIcons.tag,
              title: l('Procedures and prices', 'الإجراءات والأسعار'),
              onTap: () => context.push('/more/procedures'),
            ),
            if (edits)
              LinkRow(
                icon: AppIcons.package,
                title: l('Stock alerts', 'تنبيهات المخزون'),
                onTap: () => showAppSheet<void>(
                  context,
                  title: l('Stock alerts', 'تنبيهات المخزون'),
                  builder: (_) => const _StockAlertsForm(),
                ),
              ),
            LinkRow(
              icon: AppIcons.globe,
              title: l('Hours, fees and booking rules', 'المواعيد والرسوم وقواعد الحجز'),
              subtitle: l('Changed on Synvera on the web', 'تُعدّل من موقع سينفيرا'),
              trailing: const Icon(AppIcons.arrowUUpLeft, size: 18, color: AppColors.muted),
              onTap: () => openExternal(context, webUri('/settings')),
            ),
          ],
        ),
        SectionHeader(l('Subscription', 'الاشتراك')),
        AsyncView(
          value: ref.watch(subscriptionProvider),
          onRetry: () => ref.invalidate(subscriptionProvider),
          loading: const LoadingRows(count: 1, height: 90),
          builder: (plan) => AppCard(
            child: Column(
              children: [
                DetailRow(l('Plan', 'الباقة'), l.name(plan.plan, plan.planAr)),
                DetailRow(
                  l('Status', 'الحالة'),
                  plan.active ? l('Active', 'نشط') : l('Not active', 'غير نشط'),
                  color: plan.active ? AppColors.success : AppColors.warning,
                ),
                if (plan.renews != null)
                  DetailRow(
                    plan.yearly ? l('Renews yearly on', 'يتجدد سنويًا في') : l('Renews on', 'يتجدد في'),
                    l.day(toCairo(plan.renews!)),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ClinicForm extends ConsumerStatefulWidget {
  const _ClinicForm(this.clinic);

  final ClinicDetails clinic;

  @override
  ConsumerState<_ClinicForm> createState() => _ClinicFormState();
}

class _ClinicFormState extends ConsumerState<_ClinicForm> with Submitting {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.clinic.name);
  late final _nameAr = TextEditingController(text: widget.clinic.nameAr);
  late final _address = TextEditingController(text: widget.clinic.address);
  late final _phone = TextEditingController(text: widget.clinic.phone);
  late final _specialty = TextEditingController(text: widget.clinic.specialty);

  @override
  void dispose() {
    for (final field in [_name, _nameAr, _address, _phone, _specialty]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final Json fields = {
      'name': _name.text.trim(),
      if (_nameAr.text.trim().isNotEmpty) 'name_ar': _nameAr.text.trim(),
      'address': _address.text.trim(),
      'phone': _phone.text.trim(),
      'specialty': _specialty.text.trim(),
    };
    final ok = await submit(
      () => ref.read(settingsApiProvider).saveClinic(fields),
      changes: const [Topic.settings],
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
          AppField(label: l('Name in English', 'الاسم بالإنجليزية'), controller: _name, maxLength: 200),
          AppField(
            label: l('Name in Arabic', 'الاسم بالعربية'),
            controller: _nameAr,
            optional: true,
            maxLength: 200,
          ),
          AppField(
            label: l('Specialty', 'التخصص'),
            controller: _specialty,
            optional: true,
            maxLength: 100,
          ),
          AppField(
            label: l('Address', 'العنوان'),
            controller: _address,
            kind: FieldKind.multiline,
            optional: true,
            maxLength: 500,
          ),
          AppField(
            label: l.phone,
            controller: _phone,
            kind: FieldKind.phone,
            optional: true,
            maxLength: 50,
            action: TextInputAction.done,
          ),
          AppButton(l.save, busy: busy, onPressed: _save),
        ],
      ),
    );
  }
}

class _StockAlertsForm extends ConsumerStatefulWidget {
  const _StockAlertsForm();

  @override
  ConsumerState<_StockAlertsForm> createState() => _StockAlertsFormState();
}

class _StockAlertsFormState extends ConsumerState<_StockAlertsForm> with Submitting {
  final _form = GlobalKey<FormState>();
  final _threshold = TextEditingController();
  final _days = TextEditingController();
  bool? _lowStock;
  bool? _expiry;

  @override
  void dispose() {
    _threshold.dispose();
    _days.dispose();
    super.dispose();
  }

  void _fill(StockAlerts alerts) {
    if (_lowStock != null) return;
    _threshold.text = '${alerts.threshold}';
    _days.text = '${alerts.expiryDays}';
    _lowStock = alerts.lowStock;
    _expiry = alerts.expiry;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final ok = await submit(
      () => ref.read(settingsApiProvider).saveStockAlerts(StockAlerts.from({
            'lowStockThreshold': int.parse(_threshold.text),
            'expiryWarningDays': int.parse(_days.text),
            'lowStockNotifications': _lowStock,
            'expiryWarnings': _expiry,
          })),
      changes: const [Topic.settings, Topic.notifications],
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return AsyncView(
      value: ref.watch(stockAlertsProvider),
      onRetry: () => ref.invalidate(stockAlertsProvider),
      builder: (alerts) {
        _fill(alerts);
        return Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              submitNotice,
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    SwitchRow(
                      title: l('Warn when stock runs low', 'تنبيه عند نقص المخزون'),
                      value: _lowStock!,
                      onChanged: (on) => setState(() => _lowStock = on),
                    ),
                    const Divider(),
                    SwitchRow(
                      title: l('Warn before items expire', 'تنبيه قبل انتهاء الصلاحية'),
                      value: _expiry!,
                      onChanged: (on) => setState(() => _expiry = on),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Gap.lg),
              AppField(
                label: l('Days of warning before expiry', 'عدد أيام التنبيه قبل الانتهاء'),
                controller: _days,
                kind: FieldKind.number,
                maxLength: 4,
              ),
              AppField(
                label: l('Low stock below', 'نقص المخزون أقل من'),
                controller: _threshold,
                kind: FieldKind.number,
                maxLength: 6,
                action: TextInputAction.done,
              ),
              AppButton(l.save, busy: busy, onPressed: _save),
            ],
          ),
        );
      },
    );
  }
}

final _allProceduresProvider = FutureProvider.autoDispose<List<Procedure>>((ref) {
  ref.dependsOn([Topic.procedures]);
  return ref.watch(consultApiProvider).procedures(activeOnly: false);
});

class ProceduresScreen extends ConsumerStatefulWidget {
  const ProceduresScreen({super.key});

  @override
  ConsumerState<ProceduresScreen> createState() => _ProceduresScreenState();
}

class _ProceduresScreenState extends ConsumerState<ProceduresScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final edits = ref.watch(viewerProvider).can(Permission.editSettings);
    return AppPage(
      title: l('Procedures and prices', 'الإجراءات والأسعار'),
      onRefresh: () => ref.refresh(_allProceduresProvider.future),
      fab: edits
          ? AddButton(l('Add procedure', 'إضافة إجراء'), onPressed: () => _open(context, null))
          : null,
      children: [
        SearchField(
          hint: l('Search procedures', 'ابحث عن إجراء'),
          onChanged: (text) => setState(() => _search = text.trim().toLowerCase()),
        ),
        const SizedBox(height: Gap.lg),
        AsyncView(
          value: ref.watch(_allProceduresProvider),
          onRetry: () => ref.invalidate(_allProceduresProvider),
          builder: (all) {
            final items = [
              for (final item in all)
                if (_search.isEmpty || '${item.name} ${item.code}'.toLowerCase().contains(_search))
                  item,
            ]..sort((a, b) => a.active == b.active ? a.name.compareTo(b.name) : (a.active ? -1 : 1));
            if (items.isEmpty) {
              return EmptyState(
                icon: AppIcons.tag,
                title: all.isEmpty
                    ? l('No procedures yet', 'لا توجد إجراءات بعد')
                    : l('Nothing matches this search', 'لا توجد نتائج لهذا البحث'),
              );
            }
            return RowGroup(
              children: [
                for (final item in items)
                  LinkRow(
                    title: item.name,
                    subtitle: item.code,
                    trailing: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(l.money(item.price), style: context.text.titleSmall!.tab),
                        if (!item.active) Pill(l('Off', 'متوقف')),
                      ],
                    ),
                    onTap: edits ? () => _open(context, item) : null,
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  void _open(BuildContext context, Procedure? item) => showAppSheet<void>(
        context,
        title: item == null
            ? context.l('Add procedure', 'إضافة إجراء')
            : context.l('Edit procedure', 'تعديل الإجراء'),
        builder: (_) => _ProcedureForm(item),
      );
}

class _ProcedureForm extends ConsumerStatefulWidget {
  const _ProcedureForm(this.existing);

  final Procedure? existing;

  @override
  ConsumerState<_ProcedureForm> createState() => _ProcedureFormState();
}

class _ProcedureFormState extends ConsumerState<_ProcedureForm> with Submitting {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _code = TextEditingController(text: widget.existing?.code);
  late final _price = TextEditingController(
    text: widget.existing == null ? '' : plainNumber(widget.existing!.price),
  );
  late bool _active = widget.existing?.active ?? true;

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final ok = await submit(
      () => ref.read(settingsApiProvider).saveProcedure(widget.existing?.id, {
            'name': _name.text.trim(),
            'code': _code.text.trim(),
            'price': num.parse(_price.text),
            'isActive': _active,
          }),
      changes: const [Topic.procedures],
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
          AppField(label: l('Name', 'الاسم'), controller: _name, maxLength: 200),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AppField(
                  label: l('Code', 'الكود'),
                  controller: _code,
                  hint: 'CL-01',
                  maxLength: 50,
                ),
              ),
              const SizedBox(width: Gap.md),
              Expanded(
                child: AppField(
                  label: l('Price', 'السعر'),
                  controller: _price,
                  kind: FieldKind.decimal,
                  suffix: l('EGP', 'ج.م'),
                  validator: (value) =>
                      num.tryParse(value) == null ? l('Enter a price', 'أدخل السعر') : null,
                ),
              ),
            ],
          ),
          AppCard(
            padding: EdgeInsets.zero,
            child: SwitchRow(
              title: l('Offered', 'متاح'),
              subtitle: l('Switched off procedures cannot be added to visits',
                  'لا يمكن إضافة الإجراءات المتوقفة إلى الكشوفات'),
              value: _active,
              onChanged: (on) => setState(() => _active = on),
            ),
          ),
          const SizedBox(height: Gap.lg),
          AppButton(l.save, busy: busy, onPressed: _save),
        ],
      ),
    );
  }
}
