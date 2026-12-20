/// The same permission map the Synvera web app uses. The server enforces it on
/// every call; here it only decides what to show.
enum Permission {
  viewPatients('view_patients'),
  editPatients('edit_patients'),
  writeNotes('write_notes'),
  sendPrescriptions('send_prescriptions'),
  bookAppointments('book_appointments'),
  manageQueue('manage_queue'),
  registerPatients('register_patients'),
  logPayments('log_payments'),
  viewBilling('view_billing'),
  viewAnalytics('view_analytics'),
  manageInventory('manage_inventory'),
  manageStaff('manage_staff'),
  editSettings('edit_settings');

  const Permission(this.key);
  final String key;

  static Permission? fromKey(String key) {
    for (final permission in values) {
      if (permission.key == key) return permission;
    }
    return null;
  }
}

enum Role {
  manager,
  doctor,
  receptionist;

  static Role? parse(String? value) => switch (value) {
        'manager' => manager,
        'doctor' => doctor,
        'receptionist' => receptionist,
        _ => null,
      };
}

const Map<Role, Set<Permission>> rolePermissions = {
  Role.manager: {...Permission.values},
  Role.doctor: {
    Permission.viewPatients,
    Permission.editPatients,
    Permission.writeNotes,
    Permission.sendPrescriptions,
    Permission.bookAppointments,
    Permission.viewAnalytics,
    Permission.manageInventory,
  },
  Role.receptionist: {
    Permission.viewPatients,
    Permission.registerPatients,
    Permission.bookAppointments,
    Permission.manageQueue,
    Permission.logPayments,
    Permission.viewBilling,
    Permission.manageInventory,
  },
};

/// Custom keys replace the role's defaults. Managing staff always stays with a
/// manager, whatever the keys say.
Set<Permission> resolvePermissions(Role role, List<String>? customKeys, {Set<Role> secondaryRoles = const {}}) {
  final granted = customKeys == null
      ? {
          ...rolePermissions[role]!,
          for (final secondary in secondaryRoles)
            if (secondary != Role.manager) ...rolePermissions[secondary]!,
        }
      : {
          for (final key in customKeys) ?Permission.fromKey(key),
        };
  return role == Role.manager ? granted : granted.difference({Permission.manageStaff});
}

/// Features that depend on the clinic's plan.
enum PlanFeature {
  aiAgent('ai_agent'),
  aiAssistant('ai_assistant'),
  auditLog('audit_log'),
  onlineBooking('online_booking'),
  images('images'),
  consentForms('consent_forms'),
  multiBranch('multi_branch');

  const PlanFeature(this.key);
  final String key;
}
