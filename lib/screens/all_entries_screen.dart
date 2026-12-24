import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/target_provider.dart';
import '../models/gold_entry.dart';
import '../theme/app_theme.dart';
import '../widgets/confirm_delete_dialog.dart';

enum EntryDateFilter { allTime, thisMonth, thisYear, custom }

bool matchesEntryDateFilter(
  DateTime entryDate,
  EntryDateFilter filter, {
  DateTime? now,
  DateTimeRange? customRange,
  DateTime? cycleStart,
  DateTime? cycleEnd,
}) {
  final ref = now ?? DateTime.now();
  switch (filter) {
    case EntryDateFilter.allTime:
      return true;
    case EntryDateFilter.thisMonth:
      if (cycleStart != null && cycleEnd != null) {
        return !entryDate.isBefore(cycleStart) && entryDate.isBefore(cycleEnd);
      }
      return entryDate.year == ref.year && entryDate.month == ref.month;
    case EntryDateFilter.thisYear:
      return entryDate.year == ref.year;
    case EntryDateFilter.custom:
      if (customRange == null) return true;
      final start = DateTime(customRange.start.year, customRange.start.month, customRange.start.day);
      final endExclusive =
          DateTime(customRange.end.year, customRange.end.month, customRange.end.day + 1);
      return !entryDate.isBefore(start) && entryDate.isBefore(endExclusive);
  }
}

class AllEntriesScreen extends StatefulWidget {
  const AllEntriesScreen({super.key});

  @override
  State<AllEntriesScreen> createState() => _AllEntriesScreenState();
}

class _AllEntriesScreenState extends State<AllEntriesScreen> {
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  int _activeFilterIndex = 0; // 0 = All, 1 = New Gold, 2 = Used Gold
  EntryDateFilter _dateFilter = EntryDateFilter.allTime;
  DateTimeRange? _customRange;

  String _formatDate(DateTime dt) {
    final month = _months[dt.month - 1];
    final day = dt.day.toString().padLeft(2, '0');
    final year = dt.year;
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$month $day, $year • $hour:$minute';
  }

  String _formatShortDate(DateTime dt) {
    return '${_months[dt.month - 1]} ${dt.day.toString().padLeft(2, '0')}';
  }

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: now,
      initialDateRange: _customRange,
    );
    if (!mounted || picked == null) return;
    setState(() {
      _customRange = picked;
      _dateFilter = EntryDateFilter.custom;
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<TargetProvider>(context);
    final allEntries = provider.sortedEntries;
    final now = DateTime.now();
    final cycleStart = provider.targets.useCycleForThisMonth
        ? provider.getCycleStart(now, provider.targets.resetDay)
        : null;
    final cycleEnd = provider.targets.useCycleForThisMonth
        ? provider.getCycleStartOfNext(now, provider.targets.resetDay)
        : null;

    // Filter list
    final List<GoldEntry> filteredEntries = allEntries.where((entry) {
      if (_activeFilterIndex == 1 && !entry.isNewGold) return false;
      if (_activeFilterIndex == 2 && entry.isNewGold) return false;
      return matchesEntryDateFilter(
        entry.dateTime,
        _dateFilter,
        now: now,
        customRange: _customRange,
        cycleStart: cycleStart,
        cycleEnd: cycleEnd,
      );
    }).toList();

    // Stats calculations
    final double totalWeight = filteredEntries.fold(0.0, (sum, item) => sum + item.weight);
    final int entriesCount = filteredEntries.length;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back,
            color: AppTheme.primaryGold,
          ),
          tooltip: 'Back',
          onPressed: () => Navigator.pop(context),
        ),
        backgroundColor: AppTheme.champagneWhite,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(
            color: AppTheme.surfaceContainerHighest,
            height: 1.0,
          ),
        ),
        title: Text(
          'Eltarget',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppTheme.primaryGold,
                fontWeight: FontWeight.bold,
              ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.surfaceContainerHigh,
              border: Border.all(color: AppTheme.outlineVariantGold),
            ),
            child: const Icon(
              Icons.person,
              size: 20,
              color: AppTheme.primaryGold,
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              // Header
              Text(
                'All Entries',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: AppTheme.onSurfaceDark,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const Text(
                'Historical weight log of precious metal assets.',
                style: TextStyle(
                  color: AppTheme.obsidianGrey,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 24),
              // Filter Chips
              Row(
                children: [
                  _buildFilterChip(0, 'All'),
                  const SizedBox(width: 8),
                  _buildFilterChip(1, 'New Gold'),
                  const SizedBox(width: 8),
                  _buildFilterChip(2, 'Used Gold'),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildDateChip(EntryDateFilter.allTime, 'All Time'),
                  _buildDateChip(EntryDateFilter.thisMonth, 'This Month'),
                  _buildDateChip(EntryDateFilter.thisYear, 'This Year'),
                  _buildChoiceChip(
                    label: _dateFilter == EntryDateFilter.custom && _customRange != null
                        ? '${_formatShortDate(_customRange!.start)} – ${_formatShortDate(_customRange!.end)}'
                        : 'Custom',
                    isActive: _dateFilter == EntryDateFilter.custom,
                    onTap: _pickCustomRange,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              // Stats Row
              Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.outlineVariantGold.withValues(alpha: 0.5)),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.obsidianDark.withValues(alpha: 0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        children: [
                          Positioned(
                            left: 0,
                            top: 0,
                            bottom: 0,
                            width: 4,
                            child: Container(color: AppTheme.metallicGold),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 12, 16, 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'TOTAL WEIGHT',
                                  style: TextStyle(
                                    color: AppTheme.obsidianGrey,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    '${totalWeight.toStringAsFixed(2)}g',
                                    style: AppTheme.dataDisplay(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.primaryGold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.outlineVariantGold.withValues(alpha: 0.5)),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.obsidianDark.withValues(alpha: 0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'ENTRIES',
                            style: TextStyle(
                              color: AppTheme.obsidianGrey,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$entriesCount',
                            style: AppTheme.dataDisplay(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.onSurfaceDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              // Entries Cards List
              if (filteredEntries.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 48),
                  alignment: Alignment.center,
                  child: const Text(
                    'No entries match the selection.',
                    style: TextStyle(
                      color: AppTheme.obsidianGrey,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filteredEntries.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final entry = filteredEntries[index];
                    return Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.outlineVariantGold.withValues(alpha: 0.5)),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.obsidianDark.withValues(alpha: 0.04),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: entry.isNewGold
                                              ? AppTheme.metallicGold
                                              : AppTheme.obsidianGrey,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        entry.isNewGold ? 'NEW GOLD' : 'USED GOLD',
                                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                              color: entry.isNewGold
                                                  ? AppTheme.primaryGold
                                                  : AppTheme.obsidianGrey,
                                              fontWeight: FontWeight.bold,
                                              letterSpacing: 1.0,
                                            ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${entry.weight.toStringAsFixed(2)}g',
                                    style: AppTheme.dataDisplay(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.onSurfaceDark,
                                    ),
                                  ),
                                ],
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete,
                                  color: AppTheme.obsidianGrey,
                                  size: 22,
                                ),
                                tooltip:
                                    'Delete entry of ${entry.weight.toStringAsFixed(2)}g logged on ${_formatDate(entry.dateTime)}',
                                onPressed: () => confirmDeleteEntry(context, entry),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.only(top: 12),
                            decoration: const BoxDecoration(
                              border: Border(
                                top: BorderSide(color: AppTheme.surfaceContainer, width: 1.0),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.calendar_today,
                                      size: 14,
                                      color: AppTheme.obsidianGrey,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      _formatDate(entry.dateTime),
                                      style: const TextStyle(
                                        color: AppTheme.obsidianGrey,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppTheme.surfaceContainerLow,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    entry.notes.isNotEmpty
                                        ? '"${entry.notes}"'
                                        : 'No notes provided for this entry.',
                                    style: TextStyle(
                                      color: AppTheme.onSurfaceDark,
                                      fontSize: 13,
                                      fontStyle: entry.notes.isNotEmpty
                                          ? FontStyle.italic
                                          : FontStyle.normal,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(int index, String label) => _buildChoiceChip(
        label: label,
        isActive: _activeFilterIndex == index,
        onTap: () => setState(() => _activeFilterIndex = index),
      );

  Widget _buildDateChip(EntryDateFilter filter, String label) => _buildChoiceChip(
        label: label,
        isActive: _dateFilter == filter,
        onTap: () => setState(() => _dateFilter = filter),
      );

  Widget _buildChoiceChip({
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return ChoiceChip(
      label: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: isActive ? const Color(0xFF554300) : AppTheme.obsidianGrey,
              fontWeight: FontWeight.bold,
            ),
      ),
      selected: isActive,
      selectedColor: AppTheme.metallicGold,
      backgroundColor: Colors.transparent,
      side: isActive ? BorderSide.none : const BorderSide(color: AppTheme.outlineVariantGold),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      showCheckmark: false,
      onSelected: (_) => onTap(),
    );
  }
}
