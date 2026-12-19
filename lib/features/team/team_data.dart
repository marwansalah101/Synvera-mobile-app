import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/data.dart';
import '../../core/i18n.dart';
import '../../core/json.dart';
import '../../core/permissions.dart';
import '../../core/session/session.dart';

String roleLabel(L10n l, Role? role) => switch (role) {
      Role.manager => l('Owner', 'المالك'),
      Role.doctor => l('Doctor', 'طبيب'),
      Role.receptionist => l('Reception', 'استقبال'),
      null => l('Staff', 'موظف'),
    };

String permissionLabel(L10n l, Permission permission) => switch (permission) {
      Permission.viewPatients => l('See patients', 'عرض المرضى'),
      Permission.editPatients => l('Edit patient files', 'تعديل ملفات المرضى'),
      Permission.writeNotes => l('Write visit notes', 'كتابة ملاحظات الكشف'),
      Permission.sendPrescriptions => l('Write and send prescriptions', 'كتابة وإرسال الروشتات'),
      Permission.bookAppointments => l('Book appointments', 'حجز المواعيد'),
      Permission.manageQueue => l('Run the queue', 'إدارة قائمة الانتظار'),
      Permission.registerPatients => l('Register patients', 'تسجيل المرضى'),
      Permission.logPayments => l('Take payments', 'تحصيل المدفوعات'),
      Permission.viewBilling => l('See billing', 'عرض الفواتير'),
      Permission.viewAnalytics => l('See analytics', 'عرض التحليلات'),
      Permission.manageInventory => l('Manage stock', 'إدارة المخزون'),
      Permission.manageStaff => l('Manage the team', 'إدارة الفريق'),
      Permission.editSettings => l('Change clinic settings', 'تعديل إعدادات العيادة'),
    };

class Member {
  Member.from(Json json)
      : id = json.text('id'),
        name = json.str('name'),
        nameAr = json.str('nameAr'),
        role = Role.parse(json.str('primaryRole')),
        secondaryRoles = {
          for (final value in json.strings('secondaryRoles')) ?Role.parse(value),
        },
        permissionKeys = json['permissionKeys'] is List ? json.strings('permissionKeys') : null,
        specialty = json.str('specialty'),
        phone = json.str('phone'),
        email = json.str('email'),
        active = json['active'] != false;

  final String id;
  final String? name;
  final String? nameAr;
  final Role? role;
  final Set<Role> secondaryRoles;

  /// Null while the member has their role's standard access.
  final List<String>? permissionKeys;
  final String? specialty;
  final String? phone;
  final String? email;
  final bool active;

  String label(L10n l) => l.name(name, nameAr);

  String roles(L10n l) => [
        roleLabel(l, role),
        for (final extra in secondaryRoles)
          extra == Role.manager ? l('Administrator', 'مسؤول') : roleLabel(l, extra),
      ].join(' · ');
}

enum InviteStatus { pending, accepted, expired, revoked }

class Invitation {
  Invitation.from(Json json)
      : id = json.text('id'),
        email = json.text('email'),
        name = json.str('recipientName'),
        role = Role.parse(json.str('role')),
        expiresAt = json.time('expiresAt'),
        status = switch (json.str('status')) {
          'accepted' => InviteStatus.accepted,
          'revoked' => InviteStatus.revoked,
          'expired' => InviteStatus.expired,
          _ => InviteStatus.pending,
        };

  final String id;
  final String email;
  final String? name;
  final Role? role;
  final DateTime? expiresAt;
  final InviteStatus status;
}

/// A stretch of days a doctor does not see patients.
class DayOff {
  DayOff.from(Json json)
      : id = json.text('id'),
        start = json.text('startDate'),
        end = json.text('endDate'),
        reason = json.str('reason'),
        status = json.text('status', 'pending');

  final String id;
  final String start;
  final String end;
  final String? reason;
  final String status;

  bool get pending => status == 'pending';
}

typedef MemberDaysOff = ({List<DayOff> pending, List<DayOff> blocked});

class TeamApi {
  const TeamApi(this._api);

  final ApiClient _api;

  Future<List<Member>> members() async => [
        for (final row in asJson(await _api.get('/api/Team/members'))?.rows('members') ??
            const <Json>[])
          Member.from(row),
      ];

  Future<void> setAccess(String memberId, Set<Role> secondaryRoles, List<String>? permissionKeys) =>
      _api.patch('/api/Team/members/$memberId/roles', {
        'secondaryRoles': [for (final role in secondaryRoles) role.name],
        'permissionKeys': permissionKeys,
      });

  Future<List<Invitation>> invitations() async => [
        for (final row in asJson(await _api.get('/api/Team/invitations'))?.rows('invitations') ??
            const <Json>[])
          Invitation.from(row),
      ];

  Future<void> invite({required String name, required String email, required Role role}) =>
      _api.post('/api/Team/invitations', {'name': name, 'email': email, 'role': role.name});

  Future<void> resendInvitation(String id) => _api.post('/api/Team/invitations/$id/resend');

  Future<void> revokeInvitation(String id) => _api.delete('/api/Team/invitations/$id');

  Future<MemberDaysOff> daysOff(String memberId) async {
    final json = asJson(await _api.get('/api/Team/members/$memberId/days-off'));
    return (
      pending: [for (final row in json?.rows('pendingRequests') ?? const <Json>[]) DayOff.from(row)],
      blocked: [for (final row in json?.rows('blockedPeriods') ?? const <Json>[]) DayOff.from(row)],
    );
  }

  Future<void> blockDays(String memberId, String start, String end, String reason) =>
      _api.post('/api/Team/members/$memberId/days-off', {
        'startDate': start,
        'endDate': end,
        'reason': reason,
      });

  Future<void> answerDayOff(String memberId, String dayOffId, {required bool approve}) =>
      _api.patch('/api/Team/members/$memberId/days-off/$dayOffId', {
        'status': approve ? 'approved' : 'rejected',
      });

  Future<void> removeDayOff(String memberId, String dayOffId) =>
      _api.delete('/api/Team/members/$memberId/days-off/$dayOffId');

  Future<List<DayOff>> myTimeOff() async => [
        for (final row in asJson(await _api.get('/api/Team/settings-time-off'))?.rows('requests') ??
            const <Json>[])
          DayOff.from(row),
      ];

  Future<void> askTimeOff(String start, String end, String reason) =>
      _api.post('/api/Team/settings-time-off', {
        'startDate': start,
        'endDate': end,
        'reason': reason,
      });
}

final teamApiProvider = Provider((ref) => TeamApi(ref.watch(apiProvider)));

final membersProvider = FutureProvider.autoDispose<List<Member>>((ref) {
  ref.dependsOn([Topic.team]);
  return ref.watch(teamApiProvider).members();
});

final invitationsProvider = FutureProvider.autoDispose<List<Invitation>>((ref) {
  ref.dependsOn([Topic.team]);
  return ref.watch(teamApiProvider).invitations();
});

final memberDaysOffProvider = FutureProvider.autoDispose.family<MemberDaysOff, String>((ref, id) {
  ref.dependsOn([Topic.timeOff]);
  return ref.watch(teamApiProvider).daysOff(id);
});

final myTimeOffProvider = FutureProvider.autoDispose<List<DayOff>>((ref) {
  ref.dependsOn([Topic.timeOff]);
  return ref.watch(teamApiProvider).myTimeOff();
});
