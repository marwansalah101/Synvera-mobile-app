import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../core/i18n.dart';
import '../core/icons.dart';
import '../core/theme.dart';
import '../features/patients/patients_data.dart';
import 'basics.dart';

/// The patient in front of the doctor: a navy card with allergies in a red
/// strip on top. This is the loudest thing in the app, and the only thing that
/// is allowed to be.
class PatientCard extends StatelessWidget {
  const PatientCard({required this.patient, this.onTap, this.actions = const [], super.key});

  final Patient patient;
  final VoidCallback? onTap;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final text = context.text;
    const radius = BorderRadius.all(Radii.xl);
    return DecoratedBox(
      decoration: const BoxDecoration(borderRadius: radius, boxShadow: Shadows.raised),
      child: ClipRRect(
        borderRadius: radius,
        child: Material(
          color: AppColors.navy,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (patient.allergies.isNotEmpty) AllergyStrip(patient.allergies),
              Ink(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.navyLift, AppColors.navy],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                ),
                child: InkWell(
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Avatar(patient.label(l), size: 50, onDark: true),
                            const SizedBox(width: Gap.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(patient.label(l), style: text.titleLarge!.white),
                                  Text(
                                    [
                                      if (patient.about(l).isNotEmpty) patient.about(l),
                                      ?patient.code,
                                    ].join('  ·  '),
                                    style: text.bodyMedium!.tab.tint(const Color(0xCCFFFFFF)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: Gap.lg),
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _Fact(l('Blood type', 'فصيلة الدم'), patient.bloodType ?? '–', ltr: true),
                              const _FactDivider(),
                              _Fact(l('Visits', 'الزيارات'), '${patient.totalVisits}'),
                              const _FactDivider(),
                              _Fact(
                                l('Last visit', 'آخر زيارة'),
                                patient.lastVisit == null ? '–' : l.dayShortIso(patient.lastVisit),
                                flex: 2,
                              ),
                            ],
                          ),
                        ),
                        if (patient.chronic.isNotEmpty) ...[
                          const SizedBox(height: Gap.md),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final condition in patient.chronic) _Chip(condition),
                            ],
                          ),
                        ],
                        if (actions.isNotEmpty) ...[
                          const SizedBox(height: Gap.lg),
                          Row(
                            children: [
                              for (final (index, action) in actions.indexed) ...[
                                if (index > 0) const SizedBox(width: Gap.sm),
                                Expanded(child: action),
                              ],
                            ],
                          ),
                        ],
                      ],
                    ),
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

/// Allergies, always in red and always first.
class AllergyStrip extends StatelessWidget {
  const AllergyStrip(this.allergies, {super.key});

  final List<String> allergies;

  @override
  Widget build(BuildContext context) => Container(
        color: AppColors.danger,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: Icon(AppIcons.warningCircleFill, size: 18, color: Colors.white),
            ),
            const SizedBox(width: Gap.sm),
            Expanded(
              child: Text(
                '${context.l('Allergy', 'حساسية')}: ${allergies.join(context.l(', ', '، '))}',
                style: context.text.titleSmall!.white,
              ),
            ),
          ],
        ),
      );
}

/// An action that sits on the navy card.
class CardAction extends StatelessWidget {
  const CardAction({required this.icon, required this.label, required this.onTap, super.key});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0x1FFFFFFF),
        borderRadius: const BorderRadius.all(Radii.md),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.xs, vertical: 9),
            child: Column(
              children: [
                Icon(icon, size: 20, color: Colors.white),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label, style: context.text.labelMedium!.white),
                ),
              ],
            ),
          ),
        ),
      );
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value, {this.ltr = false, this.flex = 1});

  final String label;
  final String value;
  final bool ltr;
  final int flex;

  @override
  Widget build(BuildContext context) => Expanded(
        flex: flex,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: context.text.labelMedium!.tint(const Color(0xB3FFFFFF))),
            const SizedBox(height: 2),
            Text(
              value,
              textDirection: ltr ? TextDirection.ltr : null,
              style: context.text.titleSmall!.white.tab,
            ),
          ],
        ),
      );
}

class _FactDivider extends StatelessWidget {
  const _FactDivider();

  @override
  Widget build(BuildContext context) => Container(
        width: 1,
        margin: const EdgeInsetsDirectional.only(end: Gap.md, start: Gap.xs),
        color: const Color(0x33FFFFFF),
      );
}

class _Chip extends StatelessWidget {
  const _Chip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: const BoxDecoration(
          color: Color(0x1FFFFFFF),
          borderRadius: BorderRadius.all(Radii.pill),
        ),
        child: Text(label, style: context.text.labelMedium!.white),
      );
}
