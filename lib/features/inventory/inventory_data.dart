import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/data.dart';
import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/json.dart';
import '../../core/session/session.dart';
import '../../widgets/basics.dart';

const itemCategories = ['medication', 'supplies', 'equipment'];

String itemCategoryLabel(L10n l, String category) => switch (category) {
      'medication' => l('Medicines', 'أدوية'),
      'supplies' => l('Supplies', 'مستلزمات'),
      'equipment' => l('Equipment', 'أجهزة'),
      _ => category,
    };

enum StockLevel { out, low, fine }

class StockItem {
  StockItem.from(Json json)
      : id = json.text('id'),
        name = json.str('name_en'),
        nameAr = json.str('name_ar'),
        category = json.text('category'),
        quantity = json.number('quantity'),
        unit = json.text('unit'),
        minStock = json.number('min_stock'),
        expiry = json.str('expiry'),
        batch = json.str('batch_no'),
        cost = json.number('unit_cost'),
        price = json.number('unit_price');

  final String id;
  final String? name;
  final String? nameAr;
  final String category;
  final num quantity;
  final String unit;
  final num minStock;
  final String? expiry;
  final String? batch;
  final num cost;
  final num price;

  String label(L10n l) => l.name(name, nameAr);

  String amount() => '${formatNumber(quantity)} $unit';

  StockLevel get level => quantity <= 0
      ? StockLevel.out
      : quantity <= minStock
          ? StockLevel.low
          : StockLevel.fine;

  /// Days until it expires. Negative once it has.
  int? daysLeft(DateTime today) => parseDay(expiry)?.difference(today).inDays;

  (String, Tone)? alert(L10n l, DateTime today) {
    final days = daysLeft(today);
    if (days != null && days < 0) return (l('Expired', 'منتهي الصلاحية'), Tone.danger);
    if (level == StockLevel.out) return (l('Out of stock', 'نفد'), Tone.danger);
    if (level == StockLevel.low) return (l('Low', 'كمية قليلة'), Tone.warning);
    if (days != null && days <= 60) {
      return (l('Expires in $days days', 'تنتهي خلال $days يوم'), Tone.warning);
    }
    return null;
  }
}

class StockLog {
  StockLog.from(Json json)
      : id = json.text('id'),
        itemId = json.str('itemId'),
        name = json.str('itemName'),
        nameAr = json.str('itemNameAr'),
        type = json.text('type'),
        quantity = json.number('quantity'),
        unit = json.text('unit'),
        cost = json.number('totalCost'),
        doctorId = json.str('doctorId'),
        at = json.time('createdAt');

  final String id;
  final String? itemId;
  final String? name;
  final String? nameAr;
  final String type;
  final num quantity;
  final String unit;
  final num cost;
  final String? doctorId;
  final DateTime? at;

  bool get isIncoming => type == 'restock' || type == 'initial';

  String label(L10n l) => switch (type) {
        'restock' => l('Restocked', 'إضافة مخزون'),
        'consumption' => l('Used', 'استهلاك'),
        'correction' => l('Corrected', 'تصحيح'),
        'expired' => l('Expired', 'انتهت صلاحيته'),
        'initial' => l('First count', 'رصيد أول المدة'),
        _ => type,
      };
}

/// Stock a doctor was given to carry.
class DoctorStock {
  DoctorStock.from(Json json)
      : id = json.text('id'),
        itemId = json.text('item_id'),
        doctorId = json.text('doctor_id'),
        quantity = json.number('quantity'),
        unit = json.text('unit'),
        name = json.str('item_name_en'),
        nameAr = json.str('item_name_ar'),
        doctorName = json.str('doctor_name'),
        doctorNameAr = json.str('doctor_name_ar');

  final String id;
  final String itemId;
  final String doctorId;
  final num quantity;
  final String unit;
  final String? name;
  final String? nameAr;
  final String? doctorName;
  final String? doctorNameAr;
}

class InventoryApi {
  const InventoryApi(this._api);

  final ApiClient _api;

  Future<List<StockItem>> items() async => [
        for (final row in asJson(await _api.get('/api/Inventory/items'))?.rows('items') ??
            const <Json>[])
          StockItem.from(row),
      ];

  Future<List<StockLog>> logs() async => [
        for (final row in asJson(await _api.get('/api/Inventory/inventory-logs'))?.rows('logs') ??
            const <Json>[])
          StockLog.from(row),
      ];

  Future<List<DoctorStock>> doctorStock({String? doctorId}) async => [
        for (final row in asJson(await _api.get(
              '/api/Inventory/doctor-stock',
              query: {'doctorId': doctorId},
            ))?.rows('stock') ??
            const <Json>[])
          if (row.number('quantity') > 0) DoctorStock.from(row),
      ];

  Future<void> create(String id, Json fields) =>
      _api.post('/api/Inventory/items', {'id': id, ...fields});

  Future<void> update(String id, Json fields) => _api.patch('/api/Inventory/items/$id', fields);

  Future<void> delete(String id) => _api.delete('/api/Inventory/items/$id');

  Future<void> restock(String requestId, String itemId, int quantity) =>
      _api.post('/api/Inventory/items/$itemId/restock', {
        'id': requestId,
        'quantityToAdd': quantity,
      });

  /// Takes from the stock the signed-in doctor carries.
  Future<void> use(String requestId, String itemId, int quantity) =>
      _api.post('/api/Inventory/items/$itemId/consume', {'id': requestId, 'quantity': quantity});

  Future<void> giveToDoctor(String requestId, String itemId, String doctorId, int quantity) =>
      _api.post('/api/Inventory/items/$itemId/allocate', {
        'id': requestId,
        'doctorId': doctorId,
        'quantity': quantity,
      });

  Future<void> returnFromDoctor(String requestId, String itemId, String doctorId, int quantity) =>
      _api.post('/api/Inventory/items/$itemId/return', {
        'id': requestId,
        'doctorId': doctorId,
        'quantity': quantity,
      });
}

final inventoryApiProvider = Provider((ref) => InventoryApi(ref.watch(apiProvider)));

final stockProvider = FutureProvider.autoDispose<List<StockItem>>((ref) {
  ref.dependsOn([Topic.inventory]);
  return ref.watch(inventoryApiProvider).items();
});

final stockLogsProvider = FutureProvider.autoDispose<List<StockLog>>((ref) {
  ref.dependsOn([Topic.inventory]);
  return ref.watch(inventoryApiProvider).logs();
});

/// Every doctor's stock, or one doctor's own.
final doctorStockProvider =
    FutureProvider.autoDispose.family<List<DoctorStock>, String?>((ref, doctorId) {
  ref.dependsOn([Topic.inventory]);
  return ref.watch(inventoryApiProvider).doctorStock(doctorId: doctorId);
});
