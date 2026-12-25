import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../models/gold_entry.dart';
import '../models/gold_targets.dart';
import '../services/storage_service.dart';

class TargetProvider extends ChangeNotifier {
  final StorageService _storageService;

  TargetProvider({StorageService? storageService})
      : _storageService = storageService ?? StorageService();

  List<GoldEntry> _entries = [];
  GoldTargets _targets = GoldTargets(newGoldTarget: 1000.0, usedGoldTarget: 1000.0, resetDay: 1);
  bool _isLoading = true;

  List<GoldEntry> get entries => _entries;
  GoldTargets get targets => _targets;
  bool get isLoading => _isLoading;

  // Initialize and load saved data
  Future<void> init() async {
    _isLoading = true;
    notifyListeners();

    try {
      _targets = await _storageService.loadTargets();
      _entries = await _storageService.loadEntries();
    } catch (_) {
      // Fall back to default targets/entries if storage fails to initialize
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Calculate the start of the current cycle based on reset day and current date
  DateTime getCycleStart(DateTime now, int resetDay) {
    final lastDayCurrent = DateTime(now.year, now.month + 1, 0).day;
    final clampedResetCurrent = resetDay.clamp(1, lastDayCurrent);

    if (now.day >= clampedResetCurrent) {
      return DateTime(now.year, now.month, clampedResetCurrent);
    } else {
      final prevYear = now.month == 1 ? now.year - 1 : now.year;
      final prevMonth = now.month == 1 ? 12 : now.month - 1;
      final lastDayPrev = DateTime(prevYear, prevMonth + 1, 0).day;
      final clampedResetPrev = resetDay.clamp(1, lastDayPrev);
      return DateTime(prevYear, prevMonth, clampedResetPrev);
    }
  }

  // Calculate when the current cycle ends (the start of the next cycle)
  DateTime getCycleStartOfNext(DateTime now, int resetDay) {
    final currentStart = getCycleStart(now, resetDay);
    final nextMonth = currentStart.month == 12 ? 1 : currentStart.month + 1;
    final nextYear = currentStart.month == 12 ? currentStart.year + 1 : currentStart.year;
    final lastDayNext = DateTime(nextYear, nextMonth + 1, 0).day;
    final clampedResetNext = resetDay.clamp(1, lastDayNext);
    return DateTime(nextYear, nextMonth, clampedResetNext);
  }

  // Entries that fall within the current monthly cycle
  List<GoldEntry> get entriesInPeriod {
    final now = DateTime.now();
    final start = getCycleStart(now, _targets.resetDay);
    final end = getCycleStartOfNext(now, _targets.resetDay);
    return _entries
        .where(
          (e) =>
              (e.dateTime.isAtSameMomentAs(start) || e.dateTime.isAfter(start)) &&
              e.dateTime.isBefore(end),
        )
        .toList();
  }

  // Single-pass totals for the current cycle
  ({double newGold, double usedGold}) get currentCycleTotals {
    double newGold = 0.0;
    double usedGold = 0.0;
    for (final entry in entriesInPeriod) {
      if (entry.isNewGold) {
        newGold += entry.weight;
      } else {
        usedGold += entry.weight;
      }
    }
    return (newGold: newGold, usedGold: usedGold);
  }

  // Sorted entries (newest first)
  List<GoldEntry> get sortedEntries {
    final sorted = List<GoldEntry>.from(_entries);
    sorted.sort((a, b) => b.dateTime.compareTo(a.dateTime));
    return sorted;
  }

  // Aggregated Weight Computations
  double get totalNewGoldWeight =>
      entriesInPeriod.where((e) => e.isNewGold).fold(0.0, (sum, e) => sum + e.weight);

  double get totalUsedGoldWeight =>
      entriesInPeriod.where((e) => !e.isNewGold).fold(0.0, (sum, e) => sum + e.weight);

  double get totalWeight => totalNewGoldWeight + totalUsedGoldWeight;

  // Progress Percentages (0.0 to 1.0)
  double get newGoldProgress =>
      _targets.newGoldTarget > 0 ? (totalNewGoldWeight / _targets.newGoldTarget).clamp(0.0, 1.0) : 0.0;

  double get usedGoldProgress =>
      _targets.usedGoldTarget > 0 ? (totalUsedGoldWeight / _targets.usedGoldTarget).clamp(0.0, 1.0) : 0.0;

  // Remaining weights to hit the target
  double get newGoldRemaining =>
      (_targets.newGoldTarget - totalNewGoldWeight).clamp(0.0, double.infinity);

  double get usedGoldRemaining =>
      (_targets.usedGoldTarget - totalUsedGoldWeight).clamp(0.0, double.infinity);

  // CRUD Actions
  Future<void> addEntry(double weight, bool isNewGold, String notes) async {
    final newEntry = GoldEntry(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      weight: weight,
      isNewGold: isNewGold,
      notes: notes,
      dateTime: DateTime.now(),
    );

    final nextEntries = [..._entries, newEntry];
    await _storageService.saveEntries(nextEntries);
    _entries = nextEntries;
    notifyListeners();
  }

  Future<void> deleteEntry(String id) async {
    final nextEntries = _entries.where((e) => e.id != id).toList();
    await _storageService.saveEntries(nextEntries);
    _entries = nextEntries;
    notifyListeners();
  }

  Future<void> updateTargets(double newGoldTarget, double usedGoldTarget, int resetDay) async {
    final nextTargets = GoldTargets(
      newGoldTarget: newGoldTarget,
      usedGoldTarget: usedGoldTarget,
      resetDay: resetDay,
      dismissKeyboardOnSubmit: _targets.dismissKeyboardOnSubmit,
      useCycleForThisMonth: _targets.useCycleForThisMonth,
    );
    await _storageService.saveTargets(nextTargets);
    _targets = nextTargets;
    notifyListeners();
  }

  Future<void> updatePreferences({
    bool? dismissKeyboardOnSubmit,
    bool? useCycleForThisMonth,
  }) async {
    final nextTargets = GoldTargets(
      newGoldTarget: _targets.newGoldTarget,
      usedGoldTarget: _targets.usedGoldTarget,
      resetDay: _targets.resetDay,
      dismissKeyboardOnSubmit: dismissKeyboardOnSubmit ?? _targets.dismissKeyboardOnSubmit,
      useCycleForThisMonth: useCycleForThisMonth ?? _targets.useCycleForThisMonth,
    );
    await _storageService.saveTargets(nextTargets);
    _targets = nextTargets;
    notifyListeners();
  }

  String exportBackupJson() => jsonEncode({
        'version': 1,
        'targets': _targets.toJson(),
        'entries': _entries.map((e) => e.toJson()).toList(),
      });

  /// Imports entries (and targets when [replace] is true) from a JSON backup.
  /// Throws [FormatException] without mutating state if the JSON is invalid.
  Future<int> importBackupJson(String rawJson, {required bool replace}) async {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic> || decoded['entries'] is! List) {
      throw const FormatException('Invalid backup JSON');
    }

    final rawEntries = decoded['entries'] as List<dynamic>;
    final List<GoldEntry> importedEntries = [];
    for (final item in rawEntries) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Invalid entry in backup JSON');
      }
      try {
        importedEntries.add(GoldEntry.fromJson(item));
      } catch (_) {
        throw const FormatException('Invalid entry in backup JSON');
      }
    }

    GoldTargets? importedTargets;
    final rawTargets = decoded['targets'];
    if (rawTargets is Map<String, dynamic>) {
      try {
        importedTargets = GoldTargets.fromJson(rawTargets);
      } catch (_) {
        throw const FormatException('Invalid targets in backup JSON');
      }
    }

    final List<GoldEntry> nextEntries;
    final int importedCount;
    if (replace) {
      nextEntries = importedEntries;
      importedCount = importedEntries.length;
    } else {
      final existingIds = _entries.map((e) => e.id).toSet();
      final added = importedEntries.where((e) => existingIds.add(e.id)).toList();
      nextEntries = [..._entries, ...added];
      importedCount = added.length;
    }

    final GoldTargets nextTargets =
        (replace && importedTargets != null) ? importedTargets : _targets;

    await _storageService.saveEntries(nextEntries);
    if (replace && importedTargets != null) {
      await _storageService.saveTargets(nextTargets);
    }

    _entries = nextEntries;
    _targets = nextTargets;
    notifyListeners();
    return importedCount;
  }
}
