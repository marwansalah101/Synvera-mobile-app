import 'package:cookie_jar/cookie_jar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:synvera_mobile/core/api/api_client.dart';
import 'package:synvera_mobile/core/api/api_exception.dart';
import 'package:synvera_mobile/core/error_text.dart';
import 'package:synvera_mobile/core/i18n.dart';

import '../support/fake_backend.dart';

void main() {
  const en = L10n(arabic: false);

  late FakeBackend backend;
  late ApiClient api;
  late List<ApiException> sessionErrors;

  setUp(() {
    backend = FakeBackend();
    sessionErrors = [];
    api = ApiClient(baseUrl: 'https://clinic.test', adapter: backend)
      ..onSessionError = sessionErrors.add;
  });

  Future<ApiException> errorFor(Reply reply) async {
    backend.routes['GET /api/patients'] = (_) => reply;
    try {
      await api.get('/api/patients');
    } on ApiException catch (error) {
      return error;
    }
    fail('the request should have failed');
  }

  test('adds the clinic to every request and leaves out empty filters', () async {
    backend.routes['GET /api/patients'] = (_) => ok({'patients': <Object>[]});
    api.clinicId = 'c1';
    await api.get('/api/patients', query: {'search': '', 'page': 2, 'status': null});
    expect(backend.sent.single.query, {'clinicId': 'c1', 'page': '2'});
  });

  test('native sessions send cookies only to their configured HTTPS origin', () async {
    final jar = CookieJar();
    final origin = Uri.parse('https://clinic.test');
    await jar.saveFromResponse(origin, [Cookie('session', 'test-token')..secure = true]);
    backend.routes['GET /api/patients'] = (_) => ok([]);
    final native = ApiClient(baseUrl: origin.toString(), cookies: jar, adapter: backend);

    await native.get('/api/patients');
    expect(backend.sent.single.headers['Cookie'], 'session=test-token');
    expect(backend.sent.single.followRedirects, isFalse);

    await expectLater(native.get('http://clinic.test/api/patients'), throwsA(isA<ApiException>()));
    await expectLater(native.get('https://other.test/api/patients'), throwsA(isA<ApiException>()));
    expect(backend.sent, hasLength(1));
  });

  test('native sessions refuse a cleartext API before sending a password', () async {
    final native = ApiClient(baseUrl: 'http://clinic.test', cookies: CookieJar(), adapter: backend);
    await expectLater(native.post('/api/auth/sign-in', {'password': 'test-password'}),
        throwsA(isA<ApiException>()));
    expect(backend.sent, isEmpty);
  });

  test('401 ends the session', () async {
    final error = await errorFor(failure(401, 'AUTH_REQUIRED'));
    expect(error.isSignedOut, isTrue);
    expect(sessionErrors, [error]);
    expect(errorText(en, error), 'Your session ended. Sign in again.');
  });

  test('401 for a wrong password does not end the session', () async {
    final error = await errorFor(failure(401, 'INVALID_CREDENTIALS'));
    expect(error.isSignedOut, isFalse);
    expect(sessionErrors, isEmpty);
  });

  test('402 with no body still reads as an inactive subscription', () async {
    final error = await errorFor(failure(402));
    expect(error.code, 'SUBSCRIPTION_INACTIVE');
    expect(error.isSubscriptionInactive, isTrue);
    expect(sessionErrors, [error]);
    expect(errorText(en, error), contains('subscription is not active'));
  });

  test('403 for a plan feature says it is outside the plan', () async {
    final error = await errorFor(failure(403, 'FEATURE_NOT_INCLUDED'));
    expect(error.isPlanLocked, isTrue);
    expect(sessionErrors, isEmpty);
    expect(errorText(en, error), contains('not part of the clinic’s plan'));
  });

  test('403 for anything else asks the owner for access', () async {
    final error = await errorFor(failure(403, 'FORBIDDEN'));
    expect(errorText(en, error), 'Your account cannot do this. Ask the clinic owner for access.');
  });

  test('409 asks to refresh, or names the clash when it is known', () async {
    expect(errorText(en, await errorFor(failure(409))), 'This was changed by someone else. Refresh and try again.');
    expect(errorText(en, await errorFor(failure(409, 'SLOT_CONFLICT'))), 'This time was just taken. Choose another slot.');
  });

  test('429 says how long to wait when the server says', () async {
    final error = await errorFor(failure(429, 'RATE_LIMITED', {'retry-after': '30'}));
    expect(error.retryAfter, const Duration(seconds: 30));
    expect(errorText(en, error), 'Too many attempts. Try again in 30 seconds.');
    expect(
      errorText(en, await errorFor(failure(429))),
      'Too many attempts. Wait a minute and try again.',
    );
  });

  test('form issues are kept by field', () async {
    final error = await errorFor((
      status: 400,
      body: {
        'error': 'VALIDATION_ERROR',
        'issues': {
          'phone': ['Invalid phone'],
        },
      },
      headers: const {},
    ));
    expect(error.issues, {
      'phone': ['Invalid phone'],
    });
  });

  test('no connection is its own error', () async {
    backend.offline = true;
    final error = await errorFor(ok(null));
    expect(error.isOffline, isTrue);
    expect(errorText(en, error), 'No connection to Synvera. Check the internet and try again.');
  });

  test('every message is written in both languages', () async {
    const ar = L10n(arabic: true);
    for (final status in [400, 401, 402, 403, 404, 409, 429, 500]) {
      final error = await errorFor(failure(status));
      expect(errorText(ar, error), isNot(errorText(en, error)), reason: '$status');
    }
  });
}
