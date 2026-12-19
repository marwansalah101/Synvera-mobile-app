import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/data.dart';
import '../../core/json.dart';
import '../../core/session/session.dart';

/// The clinic's name and contact details, the part of its settings the API
/// can read back.
class ClinicDetails {
  ClinicDetails.from(Json json)
      : name = json.str('name'),
        nameAr = json.str('name_ar'),
        address = json.str('address'),
        phone = json.str('phone'),
        specialty = json.str('specialty');

  final String? name;
  final String? nameAr;
  final String? address;
  final String? phone;
  final String? specialty;
}

class StockAlerts {
  StockAlerts.from(Json json)
      : threshold = json.integer('lowStockThreshold'),
        expiryDays = json.integer('expiryWarningDays'),
        lowStock = json['lowStockNotifications'] != false,
        expiry = json['expiryWarnings'] != false;

  final int threshold;
  final int expiryDays;
  final bool lowStock;
  final bool expiry;
}

class Subscription {
  Subscription.from(Json json)
      : status = json.object('subscription')?.str('status'),
        renews = json.object('subscription')?.time('currentPeriodEnd'),
        yearly = json.object('subscription')?.str('billingInterval') == 'yearly',
        plan = json.object('plan')?.str('display_name') ?? json.object('plan')?.str('name'),
        planAr = json.object('plan')?.str('display_name_ar');

  final String? status;
  final DateTime? renews;
  final bool yearly;
  final String? plan;
  final String? planAr;

  bool get active => status == 'active' || status == 'trialing';
}

class SettingsApi {
  const SettingsApi(this._api, this._clinicId);

  final ApiClient _api;
  final String _clinicId;

  Future<ClinicDetails> clinic() async {
    final rows = asJson(await _api.get('/api/clinic/branches'))?.rows('branches') ?? const [];
    return ClinicDetails.from(
      rows.where((row) => row.str('id') == _clinicId).firstOrNull ?? rows.firstOrNull ?? const {},
    );
  }

  Future<void> saveClinic(Json fields) => _api.patch('/api/clinic', fields);

  Future<StockAlerts> stockAlerts() async => StockAlerts.from(
      asJson(await _api.get('/api/Settings/inventory'))?.object('inventory') ?? const {});

  Future<void> saveStockAlerts(StockAlerts alerts) => _api.patch('/api/Settings/inventory', {
        'lowStockThreshold': alerts.threshold,
        'expiryWarningDays': alerts.expiryDays,
        'lowStockNotifications': alerts.lowStock,
        'expiryWarnings': alerts.expiry,
      });

  Future<Subscription> subscription() async =>
      Subscription.from(asJson(await _api.get('/api/subscription')) ?? const {});

  Future<void> saveProcedure(String? id, Json fields) => id == null
      ? _api.post('/api/procedures', fields)
      : _api.patch('/api/procedures/$id', fields);
}

final settingsApiProvider = Provider.autoDispose(
  (ref) => SettingsApi(ref.watch(apiProvider), ref.watch(viewerProvider).clinicId),
);

final clinicDetailsProvider = FutureProvider.autoDispose<ClinicDetails>((ref) {
  ref.dependsOn([Topic.settings]);
  return ref.watch(settingsApiProvider).clinic();
});

final stockAlertsProvider = FutureProvider.autoDispose<StockAlerts>((ref) {
  ref.dependsOn([Topic.settings]);
  return ref.watch(settingsApiProvider).stockAlerts();
});

final subscriptionProvider = FutureProvider.autoDispose<Subscription>((ref) {
  ref.dependsOn([Topic.settings]);
  return ref.watch(settingsApiProvider).subscription();
});
