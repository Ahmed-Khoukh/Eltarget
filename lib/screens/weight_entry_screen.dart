import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/target_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/confirm_delete_dialog.dart';
import 'all_entries_screen.dart';

class WeightEntryScreen extends StatefulWidget {
  final FocusNode? weightFocusNode;
  const WeightEntryScreen({super.key, this.weightFocusNode});

  @override
  State<WeightEntryScreen> createState() => _WeightEntryScreenState();
}

class _WeightEntryScreenState extends State<WeightEntryScreen> {
  final TextEditingController _weightController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  bool _isNewGold = true; // category selection state
  bool _isSubmitting = false;
  String? _weightError;

  @override
  void dispose() {
    _weightController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submitEntry() async {
    if (_isSubmitting) return;
    final String weightText = _weightController.text.trim();
    final double? weight = double.tryParse(weightText);

    if (weight == null || !weight.isFinite || weight <= 0 || weight > 1000000) {
      setState(() {
        _weightError = 'Please enter a valid weight in grams';
      });
      return;
    }

    final provider = Provider.of<TargetProvider>(context, listen: false);
    final bool loggedIsNew = _isNewGold;
    setState(() => _isSubmitting = true);
    try {
      await provider.addEntry(weight, loggedIsNew, _notesController.text.trim());
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to save entry. Please try again.'),
          backgroundColor: Color(0xFFBA1A1A),
        ),
      );
      return;
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }

    if (!mounted) return;

    // Clear input fields and dismiss keyboard if enabled
    _weightController.clear();
    _notesController.clear();
    if (provider.targets.dismissKeyboardOnSubmit) {
      FocusManager.instance.primaryFocus?.unfocus();
    }
    setState(() {
      _isNewGold = true;
      _weightError = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Added ${weight.toStringAsFixed(2)}g of ${loggedIsNew ? "New" : "Used"} Gold successfully'),
        backgroundColor: AppTheme.primaryGold,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<TargetProvider>(context);
    final recentEntries = provider.sortedEntries.take(3).toList();

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),
            // Header
            Semantics(
              header: true,
              child: Text(
                'Precision Entry',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: AppTheme.onSurfaceDark,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
            const Text(
              'Log current bullion and jewelry weights',
              style: TextStyle(
                color: AppTheme.obsidianGrey,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 24),
            // Entry Form Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.outlineVariantGold),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.obsidianDark.withValues(alpha: 0.05),
                    blurRadius: 32,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Weight Input
                  TextField(
                    controller: _weightController,
                    focusNode: widget.weightFocusNode,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textInputAction: TextInputAction.done,
                    onEditingComplete: () {},
                    onSubmitted: (_) => _submitEntry(),
                    onChanged: (_) {
                      if (_weightError != null) {
                        setState(() => _weightError = null);
                      }
                    },
                    style: AppTheme.dataDisplay(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.obsidianDark,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Weight (Grams)',
                      labelStyle: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: AppTheme.obsidianGrey,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                      hintText: '0.00',
                      hintStyle: AppTheme.dataDisplay(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.obsidianGrey.withValues(alpha: 0.5),
                      ),
                      errorText: _weightError,
                      suffixText: 'g',
                      suffixStyle: const TextStyle(
                        fontSize: 20,
                        color: AppTheme.obsidianGrey,
                        fontWeight: FontWeight.bold,
                      ),
                      fillColor: AppTheme.surfaceContainerLow,
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Category Toggle
                  Text(
                    'METAL CATEGORY',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppTheme.obsidianGrey,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Semantics(
                    label: 'Metal Category',
                    child: SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment<bool>(
                            value: true,
                            label: Text('NEW GOLD', style: TextStyle(fontWeight: FontWeight.bold)),
                            icon: Icon(Icons.scale, size: 16),
                          ),
                          ButtonSegment<bool>(
                            value: false,
                            label: Text('USED GOLD', style: TextStyle(fontWeight: FontWeight.bold)),
                            icon: Icon(Icons.history, size: 16),
                          ),
                        ],
                        selected: {_isNewGold},
                        onSelectionChanged: (Set<bool> newSelection) {
                          setState(() {
                            _isNewGold = newSelection.first;
                          });
                        },
                        style: SegmentedButton.styleFrom(
                          selectedBackgroundColor: AppTheme.metallicGold,
                          selectedForegroundColor: const Color(0xFF554300),
                          foregroundColor: AppTheme.obsidianGrey,
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          side: const BorderSide(color: AppTheme.outlineVariantGold),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Transaction Notes
                  TextField(
                    controller: _notesController,
                    maxLines: 3,
                    style: const TextStyle(
                      color: AppTheme.onSurfaceDark,
                      fontSize: 14,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Transaction Notes',
                      labelStyle: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: AppTheme.obsidianGrey,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                      hintText: 'Identify hallmarks, origin, or specific customer requests...',
                      hintStyle: const TextStyle(
                        color: AppTheme.obsidianGrey,
                        fontSize: 13,
                      ),
                      fillColor: AppTheme.surfaceContainerLow,
                      contentPadding: const EdgeInsets.all(16),
                    ),
                  ),
                  const SizedBox(height: 24),
                  // ADD ENTRY CTA
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _isSubmitting ? null : _submitEntry,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.obsidianDark,
                        foregroundColor: AppTheme.metallicGold,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        elevation: 4,
                      ),
                      icon: const Icon(Icons.add_circle, size: 20),
                      label: Text(
                        'ADD ENTRY',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: AppTheme.metallicGold,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            // Recent Entries Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Recent Entries',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppTheme.onSurfaceDark,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AllEntriesScreen(),
                      ),
                    );
                  },
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  child: Text(
                    'VIEW ALL',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppTheme.primaryGold,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Entries List
            if (recentEntries.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 24),
                alignment: Alignment.center,
                child: const Text(
                  'No recent entries logged.',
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
                itemCount: recentEntries.length,
                separatorBuilder: (context, index) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final entry = recentEntries[index];
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.champagneWhite,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.outlineVariantGold),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: entry.isNewGold
                                ? AppTheme.metallicGold.withValues(alpha: 0.1)
                                : AppTheme.obsidianGrey.withValues(alpha: 0.1),
                          ),
                          child: Icon(
                            entry.isNewGold ? Icons.scale : Icons.history,
                            color: entry.isNewGold ? AppTheme.primaryGold : AppTheme.obsidianGrey,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    '${entry.weight.toStringAsFixed(2)}g',
                                    style: AppTheme.dataDisplay(
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.onSurfaceDark,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: entry.isNewGold
                                          ? AppTheme.metallicGold.withValues(alpha: 0.2)
                                          : AppTheme.surfaceContainerHighest,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      entry.isNewGold ? 'NEW' : 'USED',
                                      style: TextStyle(
                                        fontSize: 8,
                                        fontWeight: FontWeight.bold,
                                        color: entry.isNewGold
                                            ? const Color(0xFF554300)
                                            : AppTheme.obsidianGrey,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                entry.notes.isNotEmpty ? entry.notes : 'No notes provided',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppTheme.obsidianGrey,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.delete,
                            color: AppTheme.obsidianGrey,
                            size: 20,
                          ),
                          tooltip:
                              'Delete entry of ${entry.weight.toStringAsFixed(2)}g ${entry.isNewGold ? "New" : "Used"} Gold',
                          onPressed: () => confirmDeleteEntry(context, entry),
                          hoverColor: const Color(0xFFFFDAD6),
                        ),
                      ],
                    ),
                  );
                },
              ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
