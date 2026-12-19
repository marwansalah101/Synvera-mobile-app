import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/data.dart';
import '../../core/json.dart';
import '../../core/session/session.dart';

class AppNotification {
  AppNotification.from(Json json)
      : id = json.text('id'),
        type = json.text('type'),
        urgent = const {'high', 'urgent', 'critical'}.contains(json.str('priority')),
        title = json.text('title'),
        message = json.str('message'),
        read = json.flag('read'),
        patientId = json.str('patient_id'),
        itemId = json.str('item_id'),
        appointmentId = json.str('appointment_id'),
        createdAt = json.time('created_at');

  final String id;
  final String type;
  final bool urgent;
  final String title;
  final String? message;
  final bool read;
  final String? patientId;
  final String? itemId;
  final String? appointmentId;
  final DateTime? createdAt;
}

class NotificationsApi {
  const NotificationsApi(this._api);

  final ApiClient _api;

  Future<({List<AppNotification> items, int unread})> list() async {
    final json = asJson(await _api.get('/api/notifications', query: {'limit': 50})) ?? const {};
    return (
      items: [for (final row in json.rows('notifications')) AppNotification.from(row)],
      unread: json.integer('unreadCount'),
    );
  }

  Future<void> markRead(String id) => _api.patch('/api/notifications/$id', {'action': 'read'});

  Future<void> clear(String id) => _api.patch('/api/notifications/$id', {'action': 'clear'});

  Future<void> markAllRead() => _api.post('/api/notifications/mark-all-read');

  Future<void> clearAll() => _api.post('/api/notifications/clear-all');
}

final notificationsApiProvider = Provider((ref) => NotificationsApi(ref.watch(apiProvider)));

final notificationsProvider = FutureProvider.autoDispose((ref) {
  ref.dependsOn([Topic.notifications]);
  return ref.watch(notificationsApiProvider).list();
});
