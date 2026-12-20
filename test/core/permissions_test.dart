import 'package:flutter_test/flutter_test.dart';
import 'package:synvera_mobile/app/router.dart';
import 'package:synvera_mobile/core/permissions.dart';
import 'package:synvera_mobile/core/session/session.dart';
import 'package:synvera_mobile/core/session/viewer.dart';
import 'package:synvera_mobile/features/shell/shell.dart';

import '../support/fixtures.dart';

Viewer _with(Role role, Set<Permission> permissions, {Set<Role> secondary = const {}}) => Viewer(
      id: 'u',
      clinicId: 'c1',
      role: role,
      permissions: permissions,
      secondaryRoles: secondary,
    );

void main() {
  group('permissions', () {
    test('each role starts with the web app defaults', () {
      expect(resolvePermissions(Role.manager, null), Permission.values.toSet());
      expect(resolvePermissions(Role.doctor, null), contains(Permission.sendPrescriptions));
      expect(resolvePermissions(Role.doctor, null), isNot(contains(Permission.viewBilling)));
      expect(resolvePermissions(Role.receptionist, null), contains(Permission.logPayments));
      expect(resolvePermissions(Role.receptionist, null), isNot(contains(Permission.writeNotes)));
    });

    test('chosen permissions replace the defaults, and unknown keys are ignored', () {
      expect(
        resolvePermissions(Role.doctor, ['view_patients', 'view_billing', 'fly']),
        {Permission.viewPatients, Permission.viewBilling},
      );
      expect(resolvePermissions(Role.doctor, []), isEmpty);
      expect(resolvePermissions(Role.receptionist, null, secondaryRoles: {Role.doctor}),
          contains(Permission.editPatients));
      expect(resolvePermissions(Role.doctor, null, secondaryRoles: {Role.manager}),
          rolePermissions[Role.doctor]);
    });

    test('only a manager can manage staff, whatever the keys say', () {
      expect(resolvePermissions(Role.receptionist, ['manage_staff']), isEmpty);
      expect(resolvePermissions(Role.manager, ['manage_staff']), {Permission.manageStaff});
    });

    test('plan features are open when the plan is unknown, and locked when left out', () {
      expect(viewerFor(Role.manager).has(PlanFeature.auditLog), isTrue);
      expect(viewerFor(Role.manager, features: {'ai_agent'}).has(PlanFeature.auditLog), isFalse);
      expect(viewerFor(Role.manager, features: {'ai_agent'}).has(PlanFeature.aiAgent), isTrue);
    });

    test('a doctor with the administrator role counts as an administrator', () {
      final doctor = _with(Role.doctor, rolePermissions[Role.doctor]!, secondary: {Role.manager});
      expect(doctor.isAdmin, isTrue);
      expect(doctor.isManager, isFalse);
      expect(doctor.seesAudit, isFalse);
    });
  });

  group('bottom bar', () {
    test('matches the plan for each role', () {
      expect(tabsFor(viewerFor(Role.manager)), [
        AppTab.home,
        AppTab.schedule,
        AppTab.patients,
        AppTab.billing,
        AppTab.more,
      ]);
      expect(tabsFor(viewerFor(Role.doctor)), [
        AppTab.home,
        AppTab.schedule,
        AppTab.patients,
        AppTab.prescriptions,
        AppTab.more,
      ]);
      expect(tabsFor(viewerFor(Role.receptionist)), [
        AppTab.home,
        AppTab.schedule,
        AppTab.patients,
        AppTab.billing,
        AppTab.more,
      ]);
    });

    test('leaves out what the account cannot open', () {
      // Reception always keeps Schedule: the live queue route accepts it.
      expect(tabsFor(_with(Role.receptionist, {Permission.viewPatients})), contains(AppTab.schedule));
      expect(tabsFor(_with(Role.doctor, {Permission.viewPatients})), [
        AppTab.home,
        AppTab.patients,
        AppTab.more,
      ]);
      expect(tabsFor(_with(Role.doctor, {...rolePermissions[Role.doctor]!, Permission.viewBilling})),
          contains(AppTab.billing));
    });
  });

  group('where the session sends the viewer', () {
    final doctor = SignedIn(viewerFor(Role.doctor));

    test('waits on the splash screen while the session loads', () {
      expect(redirectFor(const SessionLoading(), '/home'), '/');
      expect(redirectFor(const SessionLoading(), '/'), isNull);
    });

    test('keeps a signed-out viewer on sign in and forgot password', () {
      expect(redirectFor(const SignedOut(), '/patients'), '/sign-in');
      expect(redirectFor(const SignedOut(), '/forgot-password'), isNull);
      expect(redirectFor(const SignedOut(), '/sign-in'), isNull);
    });

    test('shows the halt screen when the account is blocked or offline', () {
      expect(redirectFor(const SessionBlocked(BlockReason.subscriptionInactive), '/home'), '/halt');
      expect(redirectFor(const SessionUnreachable(), '/halt'), isNull);
    });

    test('takes a signed-in viewer home, away from the sign-in pages and closed tabs', () {
      expect(redirectFor(doctor, '/sign-in'), '/home');
      expect(redirectFor(doctor, '/'), '/home');
      expect(redirectFor(doctor, '/billing'), '/home');
      expect(redirectFor(doctor, '/prescriptions'), isNull);
      expect(redirectFor(doctor, '/prescriptions/new'), isNull);
      expect(redirectFor(doctor, '/patient/p1'), isNull);
      expect(redirectFor(doctor, '/patient/p1/edit'), isNull);
      expect(redirectFor(SignedIn(viewerFor(Role.receptionist)), '/patient/p1/edit'), '/home');
    });
  });
}
