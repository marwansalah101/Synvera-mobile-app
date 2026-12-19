import '../json.dart';
import '../permissions.dart';

/// The signed-in member of staff, with what they may see.
class Viewer {
  const Viewer({
    required this.id,
    required this.clinicId,
    required this.role,
    required this.permissions,
    this.secondaryRoles = const {},
    this.name,
    this.nameAr,
    this.email,
    this.clinicName,
    this.clinicNameAr,
    this.clinicPhone,
    this.clinicAddress,
    this.features,
    this.planName,
  });

  final String id;
  final String clinicId;
  final Role role;
  final Set<Role> secondaryRoles;
  final Set<Permission> permissions;
  final String? name;
  final String? nameAr;
  final String? email;
  final String? clinicName;
  final String? clinicNameAr;
  final String? clinicPhone;
  final String? clinicAddress;
  final String? planName;

  /// Null when the plan could not be read. Nothing is shown as locked then;
  /// the server still refuses what the plan does not include.
  final Set<String>? features;

  bool can(Permission permission) => permissions.contains(permission);
  bool has(PlanFeature feature) => features == null || features!.contains(feature.key);

  bool get isManager => role == Role.manager;

  /// Sees patients: a doctor, or an owner who also practises.
  bool get isDoctor => role == Role.doctor || secondaryRoles.contains(Role.doctor);

  /// The queue route accepts reception, or an administrator who was given it.
  bool get runsQueue =>
      role == Role.receptionist ||
      (can(Permission.manageQueue) && (isManager || secondaryRoles.contains(Role.manager)));

  bool get isAdmin => isManager || secondaryRoles.contains(Role.manager);

  /// The audit log is kept for the manager alone.
  bool get seesAudit => isManager;
}

/// The plan's features arrive either as a list of keys or as a map of flags.
Set<String>? readFeatures(Object? value) {
  if (value is List) return {for (final item in value) '$item'};
  final map = asJson(value);
  if (map == null) return null;
  return {
    for (final entry in map.entries)
      if (entry.value == true || (asJson(entry.value)?.flag('enabled') ?? false)) entry.key,
  };
}
