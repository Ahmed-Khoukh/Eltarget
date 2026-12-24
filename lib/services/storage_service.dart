import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/gold_entry.dart';
import '../models/gold_targets.dart';

class StorageService {
  static const String _keyEntries = 'eltarget_entries';
  static const String _keyTargets = 'eltarget_targets';

  Future<List<GoldEntry>> loadEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final String? entriesJson = prefs.getString(_keyEntries);
    if (entriesJson == null) return [];

    try {
      final List<dynamic> decoded = jsonDecode(entriesJson) as List<dynamic>;
      final List<GoldEntry> validEntries = [];
      for (final item in decoded) {
        try {
          if (item is Map<String, dynamic>) {
            validEntries.add(GoldEntry.fromJson(item));
          }
        } catch (_) {
          // Skip corrupted entry instead of wiping valid history
        }
      }
      return validEntries;
    } catch (e) {
      return [];
    }
  }

  Future<void> saveEntries(List<GoldEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    final List<Map<String, dynamic>> rawList =
        entries.map((e) => e.toJson()).toList();
    final String entriesJson = jsonEncode(rawList);
    await prefs.setString(_keyEntries, entriesJson);
  }

  Future<GoldTargets> loadTargets() async {
    final prefs = await SharedPreferences.getInstance();
    final String? targetsJson = prefs.getString(_keyTargets);
    if (targetsJson == null) {
      return GoldTargets(newGoldTarget: 1000.0, usedGoldTarget: 1000.0, resetDay: 1);
    }

    try {
      return GoldTargets.fromJson(jsonDecode(targetsJson) as Map<String, dynamic>);
    } catch (e) {
      return GoldTargets(newGoldTarget: 1000.0, usedGoldTarget: 1000.0, resetDay: 1);
    }
  }

  Future<void> saveTargets(GoldTargets targets) async {
    final prefs = await SharedPreferences.getInstance();
    final String targetsJson = jsonEncode(targets.toJson());
    await prefs.setString(_keyTargets, targetsJson);
  }
}
