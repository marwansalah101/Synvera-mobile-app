import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/i18n.dart';
import '../core/icons.dart';
import '../core/permissions.dart';
import '../core/session/session.dart';
import '../core/session/viewer.dart';
import '../features/analytics/analytics_screen.dart';
import '../features/assistant/assistant_screen.dart';
import '../features/audit/audit_screen.dart';
import '../features/auth/auth_screens.dart';
import '../features/billing/billing_screen.dart';
import '../features/billing/expenses_screen.dart';
import '../features/billing/invoice_screens.dart';
import '../features/consult/consult_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/inventory/inventory_screens.dart';
import '../features/more/more_screen.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/patients/patient_file_screen.dart';
import '../features/patients/patients_data.dart';
import '../features/patients/patients_screen.dart';
import '../features/plans/plans_screens.dart';
import '../features/prescriptions/prescriptions_data.dart';
import '../features/prescriptions/prescriptions_screen.dart';
import '../features/schedule/booking_screens.dart';
import '../features/schedule/schedule_data.dart';
import '../features/schedule/schedule_screen.dart';
import '../features/settings/settings_screens.dart';
import '../features/shell/shell.dart';
import '../features/team/team_data.dart';
import '../features/team/team_screens.dart';
import '../features/team/time_off_screen.dart';
import '../features/whatsapp/whatsapp_screen.dart';
import '../widgets/states.dart';

/// Where the session sends the viewer, or null to stay.
///
/// The tabs are the only screens with the bottom bar; every other screen is
/// pushed over it.
String? redirectFor(SessionState session, String location) {
  const signedOutPages = {'/sign-in', '/forgot-password'};
  return switch (session) {
    SessionLoading() => location == '/' ? null : '/',
    SignedOut() => signedOutPages.contains(location) ? null : '/sign-in',
    SessionUnreachable() || SessionBlocked() => location == '/halt' ? null : '/halt',
    SignedIn(:final viewer) => _signedInRedirect(viewer, location),
  };
}

String? _signedInRedirect(Viewer viewer, String location) {
  const outside = {'/', '/sign-in', '/forgot-password', '/halt'};
  if (outside.contains(location)) return '/home';
  if (location.startsWith('/patient/') && location.endsWith('/edit') &&
      !viewer.can(Permission.editPatients)) {
    return '/home';
  }
  final tab = AppTab.values.where((tab) => tab.path == location).firstOrNull;
  if (tab != null && !tabsFor(viewer).contains(tab)) return '/home';
  return null;
}

final routerProvider = Provider<GoRouter>((ref) {
  final sessionChanged = ValueNotifier(0);
  ref.listen(sessionProvider, (_, _) => sessionChanged.value++);
  final router = GoRouter(
    initialLocation: '/',
    refreshListenable: sessionChanged,
    redirect: (context, state) => redirectFor(ref.read(sessionProvider), state.matchedLocation),
    routes: appRoutes,
  );
  ref.onDispose(() {
    router.dispose();
    sessionChanged.dispose();
  });
  return router;
});

GoRoute _page(String path, Widget Function(GoRouterState state) build) =>
    GoRoute(path: path, builder: (context, state) => build(state));

/// A screen opened with an object it needs. Opened any other way, for example
/// after a browser reload, it explains instead of failing.
GoRoute _withExtra<T>(String path, Widget Function(T extra, GoRouterState state) build) =>
    GoRoute(
      path: path,
      builder: (context, state) => switch (state.extra) {
        final T extra => build(extra, state),
        _ => const _Lost(),
      },
    );

/// A visit screen needs the patient as well as the visit.
GoRoute _visit(String path, Widget Function(String visitId, String patientId) build) => GoRoute(
      path: path,
      builder: (context, state) => switch (state.uri.queryParameters['patientId']) {
        final String patientId => build(state.pathParameters['visitId']!, patientId),
        null => const _Lost(),
      },
    );

BookingDraft _draft(GoRouterState state) => switch (state.extra) {
      final BookingDraft draft => draft,
      _ => BookingDraft(date: state.uri.queryParameters['date']),
    };

String _id(GoRouterState state) => state.pathParameters['id']!;

/// Pushed screens come first, so a path such as `/prescriptions/new` is not
/// taken for the prescriptions tab.
final List<RouteBase> appRoutes = [
  _page('/', (_) => const SplashScreen()),
  _page('/sign-in', (_) => const SignInScreen()),
  _page('/forgot-password', (_) => const ForgotPasswordScreen()),
  _page('/halt', (_) => const SessionHaltScreen()),

  // Daily work
  _page('/notifications', (_) => const NotificationsScreen()),
  _page('/queue', (_) => const QueueScreen()),
  _page('/requests', (_) => const BookingRequestsScreen()),
  _page('/book', (state) => BookScreen(draft: _draft(state))),
  _page('/walk-in', (state) => WalkInScreen(draft: _draft(state))),
  _withExtra<Appointment>('/reschedule', (appointment, _) => RescheduleScreen(appointment)),

  // Clinical
  _page('/patients/new', (_) => const PatientFormScreen()),
  _page('/patient/:id', (state) => PatientFileScreen(_id(state))),
  _withExtra<Patient>('/patient/:id/edit', (patient, _) => PatientFormScreen(patient: patient)),
  _visit('/visit/:visitId', (visitId, patientId) => ConsultScreen(visitId: visitId, patientId: patientId)),
  _visit(
    '/visit/:visitId/summary',
    (visitId, patientId) => VisitSummaryScreen(visitId: visitId, patientId: patientId),
  ),
  _page('/prescriptions/new', (state) => PrescriptionFormScreen(draft: _draft(state))),
  _withExtra<Prescription>(
    '/prescriptions/edit',
    (prescription, _) => PrescriptionFormScreen(existing: prescription),
  ),
  _page('/plan/:id', (state) => PlanScreen(_id(state))),

  // Money and stock
  _page('/invoice/:id', (state) => InvoiceScreen(_id(state))),
  _page('/invoices/new', (state) => NewInvoiceScreen(draft: _draft(state))),
  _page('/expenses', (_) => const ExpensesScreen()),
  _page('/inventory', (_) => const InventoryScreen()),
  _page('/inventory/item/:id', (state) => StockItemScreen(_id(state))),
  _page('/inventory/doctors', (_) => const DoctorStockScreen()),
  _page('/inventory/history', (_) => const StockHistoryScreen()),

  // From the More tab
  _page('/more/prescriptions', (_) => const PrescriptionsScreen()),
  _page('/more/billing', (_) => const BillingScreen()),
  _page('/more/plans', (_) => const PlansScreen()),
  _page('/more/follow-ups', (_) => const FollowUpsScreen()),
  _page('/more/analytics', (_) => const AnalyticsScreen()),
  _page('/more/team', (_) => const TeamScreen()),
  _page('/more/team/:id', (state) => MemberScreen(_id(state), initial: state.extra as Member?)),
  _page('/more/time-off', (_) => const TimeOffScreen()),
  _page('/more/settings', (_) => const SettingsScreen()),
  _page('/more/procedures', (_) => const ProceduresScreen()),
  _page('/more/whatsapp', (_) => const WhatsAppScreen()),
  _page('/more/assistant', (_) => const AssistantScreen()),
  _page('/more/audit', (_) => const AuditScreen()),

  // The tabs, in [AppTab] order.
  StatefulShellRoute.indexedStack(
    builder: (context, state, shell) => AppShell(shell: shell),
    branches: [
      for (final tab in AppTab.values)
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: tab.path,
              builder: (context, state) => switch (tab) {
                AppTab.home => const DashboardScreen(),
                AppTab.schedule => const ScheduleScreen(),
                AppTab.patients => const PatientsScreen(),
                AppTab.billing => const BillingScreen(),
                AppTab.prescriptions => const PrescriptionsScreen(),
                AppTab.more => const MoreScreen(),
              },
            ),
          ],
        ),
    ],
  ),
];

class _Lost extends StatelessWidget {
  const _Lost();

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Scaffold(
      body: SafeArea(
        child: EmptyState(
          icon: AppIcons.arrowUUpLeft,
          title: l('This page needs to be opened again', 'يلزم فتح هذه الصفحة من جديد'),
          message: l(
            'It was opened without the details it shows. Go back and open it from the list.',
            'فُتحت بدون البيانات التي تعرضها. ارجع وافتحها من القائمة.',
          ),
          action: l('Go to home', 'إلى الرئيسية'),
          onAction: () => context.go('/home'),
        ),
      ),
    );
  }
}
