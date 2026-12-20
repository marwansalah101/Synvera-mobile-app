import 'dart:async';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../api/api_exception.dart';
import '../api/cookies.dart';
import '../config.dart';
import '../json.dart';
import '../permissions.dart';
import '../storage.dart';
import 'viewer.dart';

final storeProvider = Provider<KeyValueStore>((ref) => const SecureStore());

final apiProvider = Provider<ApiClient>((ref) {
  final store = ref.watch(storeProvider);
  return ApiClient(
    baseUrl: AppConfig.apiBaseUrl,
    // A browser keeps cookies itself and does not let scripts read them.
    cookies: kIsWeb ? null : PersistCookieJar(storage: EncryptedCookieStorage(store)),
  );
});

sealed class SessionState {
  const SessionState();
}

class SessionLoading extends SessionState {
  const SessionLoading();
}

/// The saved session could not be checked because there is no connection.
class SessionUnreachable extends SessionState {
  const SessionUnreachable();
}

class SignedOut extends SessionState {
  const SignedOut({this.expired = false});

  final bool expired;
}

enum BlockReason { subscriptionInactive, setupIncomplete, notClinicStaff }

/// Signed in, but this account cannot use the app yet.
class SessionBlocked extends SessionState {
  const SessionBlocked(this.reason);

  final BlockReason reason;
}

class SignedIn extends SessionState {
  const SignedIn(this.viewer);

  final Viewer viewer;
}

final sessionProvider = NotifierProvider<SessionController, SessionState>(SessionController.new);

/// The signed-in viewer. Only read below the signed-in part of the app.
final viewerProvider = NotifierProvider<ViewerHolder, Viewer>(ViewerHolder.new);

class ViewerHolder extends Notifier<Viewer> {
  @override
  Viewer build() {
    final session = ref.watch(sessionProvider);
    if (session is SignedIn) return session.viewer;
    // When the session ends, the signed-in screens stay mounted for a moment
    // while the router takes them away. They keep the last viewer until then.
    return stateOrNull ?? (throw StateError('No one is signed in'));
  }
}

class SessionController extends Notifier<SessionState> {
  ApiClient get _api => ref.read(apiProvider);

  @override
  SessionState build() {
    ref.read(apiProvider).onSessionError = _onSessionError;
    unawaited(Future.microtask(restore));
    return const SessionLoading();
  }

  /// Signs back in from the saved cookies, if they are still good.
  Future<void> restore() async {
    state = const SessionLoading();
    try {
      state = await _load();
    } on ApiException catch (error) {
      state = _stateFor(error);
    }
  }

  /// Throws [ApiException] when the details are wrong, so the form can say so.
  Future<void> signIn(String email, String password) async {
    _api.clinicId = null;
    final result = asJson(await _api.post('/api/auth/sign-in', {
      'email': email.trim(),
      'password': password,
    }));
    final user = result?.object('user');
    if (user?.str('role') == 'platform_admin') {
      await signOut();
      state = const SessionBlocked(BlockReason.notClinicStaff);
      return;
    }
    try {
      state = await _load();
    } on ApiException catch (error) {
      if (error.isOffline) rethrow;
      state = _stateFor(error);
    }
  }

  Future<void> signOut() async {
    try {
      await _api.post('/api/auth/sign-out');
    } on ApiException {
      // The cookies are dropped below either way.
    }
    await _forget();
    state = const SignedOut();
  }

  Future<void> requestPasswordCode(String email) =>
      _api.post('/api/auth/forgot-password', {'email': email.trim()});

  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) =>
      _api.post('/api/auth/reset-password', {
        'email': email.trim(),
        'code': code.trim(),
        'newPassword': newPassword,
      });

  Future<void> _forget() async {
    _api.clinicId = null;
    await _api.cookies?.deleteAll();
  }

  void _onSessionError(ApiException error) {
    if (state is! SignedIn) return;
    state = _stateFor(error);
  }

  SessionState _stateFor(ApiException error) {
    if (error.isSubscriptionInactive) return const SessionBlocked(BlockReason.subscriptionInactive);
    if (error.status == 401) {
      unawaited(_forget());
      return SignedOut(expired: state is SignedIn);
    }
    if (error.code == 'ACCOUNT_INACTIVE') return const SessionBlocked(BlockReason.notClinicStaff);
    return const SessionUnreachable();
  }

  Future<SessionState> _load() async {
    _api.clinicId = null;
    final me = asJson(await _api.get('/api/auth/me')) ?? const {};
    if (me.str('role') == 'platform_admin') {
      return const SessionBlocked(BlockReason.notClinicStaff);
    }
    final id = me.str('id');
    final clinicId = me.str('clinic_id');
    final role = Role.parse(me.str('role'));
    if (id == null || clinicId == null || role == null) {
      return const SessionBlocked(BlockReason.setupIncomplete);
    }
    _api.clinicId = clinicId;

    // The profile decides what is shown, so it must load. The clinic's name and
    // plan are extras: the app still works without them.
    final [profile, subscription, branches] = await Future.wait<dynamic>([
      _api.get('/api/Team/members/$id'),
      _optional('/api/subscription'),
      _optional('/api/clinic/branches'),
    ]);
    final member = asJson(profile)?.object('member') ?? const <String, dynamic>{};
    final plan = asJson(subscription);
    final clinic = asJson(branches)
        ?.rows('branches')
        .where((branch) => branch.str('id') == clinicId)
        .firstOrNull;
    final secondaryRoles = {
      for (final value in member.strings('secondaryRoles')) ?Role.parse(value),
    };

    return SignedIn(Viewer(
      id: id,
      clinicId: clinicId,
      role: role,
      secondaryRoles: secondaryRoles,
      permissions: resolvePermissions(
        role,
        member['permissionKeys'] is List ? member.strings('permissionKeys') : null,
        secondaryRoles: secondaryRoles,
      ),
      name: me.str('name') ?? member.str('name'),
      nameAr: me.str('name_ar') ?? member.str('nameAr'),
      email: me.str('email') ?? member.str('email'),
      clinicName: clinic?.str('name'),
      clinicNameAr: clinic?.str('name_ar'),
      clinicPhone: clinic?.str('phone'),
      clinicAddress: clinic?.str('address'),
      features: readFeatures(plan?.object('entitlements')?['features']),
      planName: plan?.object('plan')?.str('display_name') ?? plan?.object('plan')?.str('name'),
    ));
  }

  Future<dynamic> _optional(String path) async {
    try {
      return await _api.get(path);
    } on ApiException catch (error) {
      if (error.isSubscriptionInactive || error.isSignedOut) rethrow;
      return null;
    }
  }
}
