import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Everything is kept on the phone only.
class Store {
  Store._(this._prefs);

  static const _billsKey = 'bills_v1';
  static const _damagedKey = 'bills_v1_damaged';

  final SharedPreferences _prefs;
  final List<Bill> bills = [];
  String ownerName = '';
  String ownerPhone = '';
  bool damaged = false;

  static Future<Store> open() async {
    final store = Store._(await SharedPreferences.getInstance());
    store.ownerName = store._prefs.getString('owner_name') ?? '';
    store.ownerPhone = store._prefs.getString('owner_phone') ?? '';
    final raw = store._prefs.getString(_billsKey);
    if (raw != null) {
      try {
        for (final b in jsonDecode(raw) as List) {
          store.bills.add(Bill.fromJson(Map<String, dynamic>.from(b as Map)));
        }
      } catch (_) {
        // Keep the unreadable data aside so it is never silently overwritten.
        store.bills.clear();
        store.damaged = true;
        await store._prefs.setString(_damagedKey, raw);
      }
    }
    return store;
  }

  Future<void> save() => _prefs.setString(
    _billsKey,
    jsonEncode([for (final b in bills) b.toJson()]),
  );

  Future<void> saveOwner(String name, String phone) async {
    ownerName = name;
    ownerPhone = phone;
    await _prefs.setString('owner_name', name);
    await _prefs.setString('owner_phone', phone);
  }
}
