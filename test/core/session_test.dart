import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synvera_mobile/core/api/api_client.dart';
import 'package:synvera_mobile/core/api/api_exception.dart';
import 'package:synvera_mobile/core/permissions.dart';
import 'package:synvera_mobile/core/session/session.dart';
import 'package:synvera_mobile/core/storage.dart';

import '../support/fake_backend.dart';

/// A receptionist with chosen permissions on a plan with two features.
Map<String, Reply Function(SentRequest)> _signedIn() => {
      'GET /api/auth/me': (_) => ok({
            'id': 'u3',
            'clinic_id': 'c1',
            'role': 'receptionist',
            'name': 'Yasmine Farouk Hassan',
            'email': 'reception@example.com',
          }),
      'GET /api/Team/members/:id': (_) => ok({
            'member': {
              'id': 'u3',
              'nameAr': 'ياسمين فاروق حسن',
              'secondaryRoles': <String>[],
              'permissionKeys': ['view_patients', 'book_appointments', 'manage_queue'],
            },
          }),
      'GET /api/subscription': (_) => ok({
            'plan': {'display_name': 'Clinic Pro'},
            'entitlements': {
              'features': ['ai_assistant', 'online_booking'],
            },
          }),
      'GET /api/clinic/branches': (_) => ok({
            'branches': [
              {'id': 'other', 'name': 'Another clinic'},
              {'id': 'c1', 'name': 'Nile Family Dental', 'name_ar': 'مركز النيل', 'phone': '0223456789'},
            ],
          }),
    };

void main() {
  late FakeBackend backend;
  late ProviderContainer container;

  ProviderContainer start(Map<String, Reply Function(SentRequest)> routes) {
    backend = FakeBackend(routes);
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        storeProvider.overrideWithValue(MemoryStore()),
        apiProvider.overrideWithValue(ApiClient(baseUrl: 'https://clinic.test', adapter: backend)),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  /// Reads the session and waits for the saved one to be checked.
  Future<SessionState> settled() async {
    container.read(sessionProvider);
    for (var i = 0; i < 20 && container.read(sessionProvider) is SessionLoading; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    return container.read(sessionProvider);
  }

  test('restores a saved session with the role, permissions, plan and clinic', () async {
    start(_signedIn());
    final session = await settled();

    expect(session, isA<SignedIn>());
    final viewer = (session as SignedIn).viewer;
    expect(viewer.id, 'u3');
    expect(viewer.clinicId, 'c1');
    expect(viewer.role, Role.receptionist);
    expect(viewer.permissions, {Permission.viewPatients, Permission.bookAppointments, Permission.manageQueue});
    expect(viewer.name, 'Yasmine Farouk Hassan');
    expect(viewer.nameAr, 'ياسمين فاروق حسن');
    expect(viewer.clinicName, 'Nile Family Dental');
    expect(viewer.planName, 'Clinic Pro');
    expect(viewer.has(PlanFeature.aiAssistant), isTrue);
    expect(viewer.has(PlanFeature.auditLog), isFalse);
    expect(container.read(viewerProvider), same(viewer));
  });

  test('asks every clinic route for the signed-in clinic', () async {
    start(_signedIn());
    await settled();
    final calls = backend.sent.where((request) => request.path != '/api/auth/me');
    expect(calls, isNotEmpty);
    expect(calls.every((request) => request.query['clinicId'] == 'c1'), isTrue);
  });

  test('still signs in when the plan and clinic details cannot load', () async {
    start({
      ..._signedIn(),
      'GET /api/subscription': (_) => failure(500),
      'GET /api/clinic/branches': (_) => failure(500),
    });
    final session = await settled();
    expect(session, isA<SignedIn>());
    expect((session as SignedIn).viewer.clinicName, isNull);
  });

  test('a session the server no longer knows shows sign in', () async {
    start({'GET /api/auth/me': (_) => failure(401, 'AUTH_REQUIRED')});
    expect(await settled(), isA<SignedOut>());
    expect((container.read(sessionProvider) as SignedOut).expired, isFalse);
  });

  test('an inactive subscription blocks the app', () async {
    start({..._signedIn(), 'GET /api/Team/members/:id': (_) => failure(402, 'SUBSCRIPTION_INACTIVE')});
    final session = await settled();
    expect(session, isA<SessionBlocked>());
    expect((session as SessionBlocked).reason, BlockReason.subscriptionInactive);
  });

  test('an account with no clinic is told to finish setting up', () async {
    start({
      'GET /api/auth/me': (_) => ok({'id': 'u9', 'role': 'manager'}),
    });
    final session = await settled();
    expect((session as SessionBlocked).reason, BlockReason.setupIncomplete);
  });

  test('a Synvera platform admin is turned away', () async {
    start({
      'GET /api/auth/me': (_) => ok({'id': 'a1', 'role': 'platform_admin'}),
    });
    expect(((await settled()) as SessionBlocked).reason, BlockReason.notClinicStaff);
  });

  test('no connection keeps the saved session for a retry', () async {
    start(_signedIn());
    backend.offline = true;
    expect(await settled(), isA<SessionUnreachable>());

    backend.offline = false;
    await container.read(sessionProvider.notifier).restore();
    expect(container.read(sessionProvider), isA<SignedIn>());
  });

  test('signing in with a wrong password throws for the form and stays signed out', () async {
    start({
      'GET /api/auth/me': (_) => failure(401, 'AUTH_REQUIRED'),
      'POST /api/auth/sign-in': (_) => failure(401, 'INVALID_CREDENTIALS'),
    });
    await settled();
    await expectLater(
      container.read(sessionProvider.notifier).signIn('a@example.com', 'wrong'),
      throwsA(isA<ApiException>().having((error) => error.code, 'code', 'INVALID_CREDENTIALS')),
    );
    expect(container.read(sessionProvider), isA<SignedOut>());
  });

  test('a 401 while signed in ends the session as expired', () async {
    start({..._signedIn(), 'GET /api/patients': (_) => failure(401, 'AUTH_REQUIRED')});
    await settled();
    await expectLater(container.read(apiProvider).get('/api/patients'), throwsA(isA<ApiException>()));
    final session = container.read(sessionProvider);
    expect(session, isA<SignedOut>());
    expect((session as SignedOut).expired, isTrue);
  });

  test('signing out drops the session even when the server cannot be reached', () async {
    start(_signedIn());
    await settled();
    backend.offline = true;
    await container.read(sessionProvider.notifier).signOut();
    expect(container.read(sessionProvider), isA<SignedOut>());
    expect(container.read(apiProvider).clinicId, isNull);
  });
}
