import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:eltarget/models/gold_entry.dart';
import 'package:eltarget/providers/target_provider.dart';
import 'package:eltarget/screens/all_entries_screen.dart';
import 'package:eltarget/services/storage_service.dart';

class _FailingStorageService extends StorageService {
  @override
  Future<void> saveEntries(List<GoldEntry> entries) => Future.error(Exception('disk full'));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('TargetProvider & Cycle Reset Tests', () {
    late TargetProvider provider;

    setUp(() {
      provider = TargetProvider();
    });

    test('Default target initialization is correct', () {
      expect(provider.targets.newGoldTarget, 1000.0);
      expect(provider.targets.usedGoldTarget, 1000.0);
      expect(provider.targets.resetDay, 1);
      expect(provider.entries.isEmpty, true);
    });

    test('Cycle start calculation on resetDay 25', () {
      // If today is Jan 15th, and reset day is 25, start should be Dec 25th
      final now = DateTime(2026, 1, 15);
      final start = provider.getCycleStart(now, 25);
      expect(start.year, 2025);
      expect(start.month, 12);
      expect(start.day, 25);
    });

    test('Cycle start calculation on resetDay 25 when past reset day', () {
      // If today is Jan 26th, and reset day is 25, start should be Jan 25th
      final now = DateTime(2026, 1, 26);
      final start = provider.getCycleStart(now, 25);
      expect(start.year, 2026);
      expect(start.month, 1);
      expect(start.day, 25);
    });

    test('Cycle start clamping for February (non-leap year)', () {
      // If today is Mar 10th, and reset day is 31, start should be Feb 28th
      final now = DateTime(2026, 3, 10);
      final start = provider.getCycleStart(now, 31);
      expect(start.year, 2026);
      expect(start.month, 2);
      expect(start.day, 28);
    });

    test('StorageService skips malformed entries without wiping valid ones', () async {
      SharedPreferences.setMockInitialValues({
        'eltarget_entries': jsonEncode([
          {
            'id': '1',
            'weight': 12.5,
            'isNewGold': true,
            'notes': 'valid',
            'dateTime': '2026-01-10T10:00:00.000',
          },
          {'id': 'bad', 'weight': 'not-a-number'},
        ]),
      });

      final entries = await StorageService().loadEntries();
      expect(entries.length, 1);
      expect(entries.first.id, '1');
      expect(entries.first.weight, 12.5);
    });

    test('TargetProvider addEntry, deleteEntry, and updateTargets persist state', () async {
      SharedPreferences.setMockInitialValues({});
      final injectedProvider = TargetProvider(storageService: StorageService());
      await injectedProvider.init();

      await injectedProvider.addEntry(25.5, false, 'used ring');
      expect(injectedProvider.entries.length, 1);
      expect(injectedProvider.totalUsedGoldWeight, 25.5);

      await injectedProvider.updateTargets(1500.5, 750.25, 15);
      expect(injectedProvider.targets.newGoldTarget, 1500.5);
      expect(injectedProvider.targets.usedGoldTarget, 750.25);
      expect(injectedProvider.targets.resetDay, 15);

      final id = injectedProvider.entries.first.id;
      await injectedProvider.deleteEntry(id);
      expect(injectedProvider.entries, isEmpty);
    });

    test('getCycleStartOfNext handles year rollover and short February clamping', () {
      final decEnd = provider.getCycleStartOfNext(DateTime(2026, 12, 20), 15);
      expect(decEnd, DateTime(2027, 1, 15));

      final jan31End = provider.getCycleStartOfNext(DateTime(2026, 1, 31), 31);
      expect(jan31End, DateTime(2026, 2, 28));
    });

    test('entriesInPeriod and currentCycleTotals exclude previous-cycle entries', () async {
      final now = DateTime.now();
      final currentStart = provider.getCycleStart(now, 1);
      final previousCycleDate = currentStart.subtract(const Duration(days: 1));

      SharedPreferences.setMockInitialValues({
        'eltarget_entries': jsonEncode([
          {
            'id': 'old',
            'weight': 100.0,
            'isNewGold': true,
            'notes': 'old cycle',
            'dateTime': previousCycleDate.toIso8601String(),
          },
          {
            'id': 'curr-new',
            'weight': 15.0,
            'isNewGold': true,
            'notes': 'current new',
            'dateTime': currentStart.toIso8601String(),
          },
          {
            'id': 'curr-used',
            'weight': 5.0,
            'isNewGold': false,
            'notes': 'current used',
            'dateTime': now.toIso8601String(),
          },
        ]),
      });

      final injectedProvider = TargetProvider(storageService: StorageService());
      await injectedProvider.init();

      expect(injectedProvider.entriesInPeriod.map((e) => e.id).toList(), ['curr-new', 'curr-used']);
      expect(injectedProvider.currentCycleTotals, (newGold: 15.0, usedGold: 5.0));
      expect(injectedProvider.totalWeight, 20.0);
    });

    test('matchesEntryDateFilter handles thisMonth, thisYear, and inclusive custom range', () {
      final ref = DateTime(2026, 12, 9);

      expect(matchesEntryDateFilter(DateTime(2026, 12, 1), EntryDateFilter.thisMonth, now: ref), true);
      expect(matchesEntryDateFilter(DateTime(2026, 11, 30), EntryDateFilter.thisMonth, now: ref), false);
      expect(matchesEntryDateFilter(DateTime(2025, 12, 9), EntryDateFilter.thisMonth, now: ref), false);

      expect(matchesEntryDateFilter(DateTime(2026, 1, 15), EntryDateFilter.thisYear, now: ref), true);
      expect(matchesEntryDateFilter(DateTime(2025, 12, 31), EntryDateFilter.thisYear, now: ref), false);

      final range = DateTimeRange(start: DateTime(2026, 11, 1), end: DateTime(2026, 11, 15));
      expect(matchesEntryDateFilter(DateTime(2026, 11, 1, 0, 0), EntryDateFilter.custom, customRange: range), true);
      expect(matchesEntryDateFilter(DateTime(2026, 11, 15, 23, 59), EntryDateFilter.custom, customRange: range), true);
      expect(matchesEntryDateFilter(DateTime(2026, 10, 31, 23, 59), EntryDateFilter.custom, customRange: range), false);
      expect(matchesEntryDateFilter(DateTime(2026, 11, 16, 0, 0), EntryDateFilter.custom, customRange: range), false);

      final cycleStart = DateTime(2026, 11, 25);
      final cycleEnd = DateTime(2026, 12, 25);
      expect(
        matchesEntryDateFilter(
          DateTime(2026, 11, 28),
          EntryDateFilter.thisMonth,
          cycleStart: cycleStart,
          cycleEnd: cycleEnd,
        ),
        true,
      );
      expect(
        matchesEntryDateFilter(
          DateTime(2026, 11, 24),
          EntryDateFilter.thisMonth,
          cycleStart: cycleStart,
          cycleEnd: cycleEnd,
        ),
        false,
      );
    });

    test('TargetProvider preferences default, persist, and survive updateTargets', () async {
      SharedPreferences.setMockInitialValues({});
      final injectedProvider = TargetProvider(storageService: StorageService());
      await injectedProvider.init();

      expect(injectedProvider.targets.dismissKeyboardOnSubmit, true);
      expect(injectedProvider.targets.useCycleForThisMonth, false);

      await injectedProvider.updatePreferences(
        dismissKeyboardOnSubmit: false,
        useCycleForThisMonth: true,
      );
      expect(injectedProvider.targets.dismissKeyboardOnSubmit, false);
      expect(injectedProvider.targets.useCycleForThisMonth, true);

      await injectedProvider.updateTargets(2000, 1500, 10);
      expect(injectedProvider.targets.dismissKeyboardOnSubmit, false);
      expect(injectedProvider.targets.useCycleForThisMonth, true);

      final reloaded = TargetProvider(storageService: StorageService());
      await reloaded.init();
      expect(reloaded.targets.dismissKeyboardOnSubmit, false);
      expect(reloaded.targets.useCycleForThisMonth, true);
    });

    test('Failed addEntry save leaves TargetProvider entries unchanged', () async {
      final failingProvider = TargetProvider(storageService: _FailingStorageService());
      await expectLater(failingProvider.addEntry(10.0, true, 'test'), throwsException);
      expect(failingProvider.entries, isEmpty);
    });

    test('exportBackupJson and importBackupJson support replace, merge, and reject invalid JSON', () async {
      final originalDate = DateTime(2026, 5, 10, 14, 30);
      SharedPreferences.setMockInitialValues({
        'eltarget_entries': jsonEncode([
          {
            'id': 'e1',
            'weight': 10.0,
            'isNewGold': true,
            'notes': 'first',
            'dateTime': originalDate.toIso8601String(),
          },
        ]),
        'eltarget_targets': jsonEncode({
          'newGoldTarget': 2500.0,
          'usedGoldTarget': 500.0,
          'resetDay': 12,
        }),
      });

      final source = TargetProvider(storageService: StorageService());
      await source.init();
      final backupJson = source.exportBackupJson();

      // Replace mode restores exact entries, timestamps, and targets
      SharedPreferences.setMockInitialValues({});
      final dest = TargetProvider(storageService: StorageService());
      await dest.init();
      final replacedCount = await dest.importBackupJson(backupJson, replace: true);
      expect(replacedCount, 1);
      expect(dest.entries.first.id, 'e1');
      expect(dest.entries.first.dateTime, originalDate);
      expect(dest.targets.newGoldTarget, 2500.0);
      expect(dest.targets.resetDay, 12);

      // Merge mode skips duplicate IDs, appends new entries, and keeps current targets
      await dest.updateTargets(3000.0, 600.0, 5);
      final mergeJson = jsonEncode({
        'version': 1,
        'targets': {'newGoldTarget': 999.0, 'usedGoldTarget': 111.0, 'resetDay': 20},
        'entries': [
          {
            'id': 'e1',
            'weight': 99.0,
            'isNewGold': false,
            'notes': 'duplicate',
            'dateTime': originalDate.toIso8601String(),
          },
          {
            'id': 'e2',
            'weight': 22.5,
            'isNewGold': false,
            'notes': 'second',
            'dateTime': DateTime(2026, 6, 1).toIso8601String(),
          },
        ],
      });
      final mergedCount = await dest.importBackupJson(mergeJson, replace: false);
      expect(mergedCount, 1);
      expect(dest.entries.length, 2);
      expect(dest.entries.first.weight, 10.0);
      expect(dest.targets.newGoldTarget, 3000.0);

      // Invalid JSON throws and leaves state intact
      await expectLater(
        dest.importBackupJson('not json', replace: true),
        throwsA(isA<FormatException>()),
      );
      expect(dest.entries.length, 2);
    });
  });
}
