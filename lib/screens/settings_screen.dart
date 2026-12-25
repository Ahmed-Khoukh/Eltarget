import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/target_provider.dart';
import '../services/app_update_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_update_dialog.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _newGoldController;
  late TextEditingController _usedGoldController;
  late TextEditingController _resetDayController;
  String? _newGoldError;
  String? _usedGoldError;
  String? _resetDayError;
  String _appVersion = '1.0.1';
  bool _checkingUpdate = false;

  String _formatTarget(double value) =>
      value == value.truncateToDouble() ? value.toStringAsFixed(0) : value.toString();

  @override
  void initState() {
    super.initState();
    final provider = Provider.of<TargetProvider>(context, listen: false);
    _newGoldController = TextEditingController(
      text: _formatTarget(provider.targets.newGoldTarget),
    );
    _usedGoldController = TextEditingController(
      text: _formatTarget(provider.targets.usedGoldTarget),
    );
    _resetDayController = TextEditingController(
      text: provider.targets.resetDay.toString(),
    );
    _loadAppVersion();
  }

  Future<void> _loadAppVersion() async {
    final version = await AppUpdateService.instance.getCurrentVersion();
    if (!mounted || version == '0.0.0') return;
    setState(() => _appVersion = version);
  }

  Future<void> _checkForUpdates() async {
    if (_checkingUpdate) return;
    setState(() => _checkingUpdate = true);
    try {
      final update = await AppUpdateService.instance.checkForUpdate(silent: false);
      if (!mounted) return;
      if (update != null) {
        await showAppUpdateDialog(context, update);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You are on the latest version'),
            backgroundColor: AppTheme.primaryGold,
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to check for updates. Please try again.'),
          backgroundColor: Color(0xFFBA1A1A),
        ),
      );
    } finally {
      if (mounted) setState(() => _checkingUpdate = false);
    }
  }

  @override
  void dispose() {
    _newGoldController.dispose();
    _usedGoldController.dispose();
    _resetDayController.dispose();
    super.dispose();
  }

  Future<void> _saveTargets() async {
    final double? newGoldTarget = double.tryParse(_newGoldController.text.trim());
    final double? usedGoldTarget = double.tryParse(_usedGoldController.text.trim());
    final int? resetDay = int.tryParse(_resetDayController.text.trim());

    final newGoldError =
        (newGoldTarget == null || !newGoldTarget.isFinite || newGoldTarget < 0)
            ? 'Please enter a valid New Gold target'
            : null;
    final usedGoldError =
        (usedGoldTarget == null || !usedGoldTarget.isFinite || usedGoldTarget < 0)
            ? 'Please enter a valid Used Gold target'
            : null;
    final resetDayError = (resetDay == null || resetDay < 1 || resetDay > 31)
        ? 'Reset day must be between 1 and 31'
        : null;

    setState(() {
      _newGoldError = newGoldError;
      _usedGoldError = usedGoldError;
      _resetDayError = resetDayError;
    });

    if (newGoldError != null || usedGoldError != null || resetDayError != null) {
      return;
    }

    final provider = Provider.of<TargetProvider>(context, listen: false);
    try {
      await provider.updateTargets(newGoldTarget!, usedGoldTarget!, resetDay!);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to save targets. Please try again.'),
          backgroundColor: Color(0xFFBA1A1A),
        ),
      );
      return;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Performance targets updated successfully'),
        backgroundColor: AppTheme.primaryGold,
      ),
    );
  }

  Future<void> _updatePreference({
    bool? dismissKeyboardOnSubmit,
    bool? useCycleForThisMonth,
  }) async {
    final provider = Provider.of<TargetProvider>(context, listen: false);
    try {
      await provider.updatePreferences(
        dismissKeyboardOnSubmit: dismissKeyboardOnSubmit,
        useCycleForThisMonth: useCycleForThisMonth,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to save preference. Please try again.'),
          backgroundColor: Color(0xFFBA1A1A),
        ),
      );
    }
  }

  Future<void> _exportBackup() async {
    final provider = Provider.of<TargetProvider>(context, listen: false);
    await Clipboard.setData(ClipboardData(text: provider.exportBackupJson()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Backup copied to clipboard (${provider.entries.length} entries)'),
        backgroundColor: AppTheme.primaryGold,
      ),
    );
  }

  Future<void> _showImportDialog() async {
    final controller = TextEditingController();
    bool replace = false;
    bool isImporting = false;
    String? errorText;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return PopScope(
              canPop: !isImporting,
              child: AlertDialog(
                backgroundColor: AppTheme.surfaceContainerLowest,
                title: const Text(
                  'Import Backup',
                  style: TextStyle(
                    color: AppTheme.obsidianDark,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment<bool>(
                              value: false,
                              label: Text('Merge', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                            ButtonSegment<bool>(
                              value: true,
                              label: Text('Replace', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ],
                          selected: {replace},
                          onSelectionChanged: isImporting
                              ? null
                              : (selection) => setDialogState(() => replace = selection.first),
                          style: SegmentedButton.styleFrom(
                            selectedBackgroundColor: AppTheme.metallicGold,
                            selectedForegroundColor: const Color(0xFF554300),
                            foregroundColor: AppTheme.obsidianGrey,
                            minimumSize: const Size.fromHeight(44),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            side: const BorderSide(color: AppTheme.outlineVariantGold),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        replace
                            ? 'Replace overwrites all current entries and targets.'
                            : 'Merge adds missing entries and keeps current targets.',
                        style: const TextStyle(color: AppTheme.obsidianGrey, fontSize: 12),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: controller,
                        maxLines: 5,
                        enabled: !isImporting,
                        onChanged: (_) {
                          if (errorText != null) setDialogState(() => errorText = null);
                        },
                        style: AppTheme.dataDisplay(fontSize: 12, color: AppTheme.onSurfaceDark),
                        decoration: InputDecoration(
                          labelText: 'Backup JSON',
                          hintText: '{"version":1,"targets":{...},"entries":[...]}',
                          errorText: errorText,
                          fillColor: AppTheme.surfaceContainerLow,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: isImporting
                              ? null
                              : () async {
                                  final data = await Clipboard.getData(Clipboard.kTextPlain);
                                  if (data?.text != null) {
                                    controller.text = data!.text!;
                                    setDialogState(() => errorText = null);
                                  }
                                },
                          icon: const Icon(Icons.paste, size: 16),
                          label: const Text('Paste'),
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: isImporting ? null : () => Navigator.pop(dialogContext),
                    child: const Text('Cancel', style: TextStyle(color: AppTheme.obsidianGrey)),
                  ),
                  ElevatedButton(
                    onPressed: isImporting
                        ? null
                        : () async {
                            final raw = controller.text.trim();
                            if (raw.isEmpty) {
                              setDialogState(() => errorText = 'Please paste backup JSON');
                              return;
                            }
                            setDialogState(() {
                              isImporting = true;
                              errorText = null;
                            });
                            final provider = Provider.of<TargetProvider>(context, listen: false);
                            try {
                              final count = await provider.importBackupJson(raw, replace: replace);
                              if (!dialogContext.mounted) return;
                              Navigator.pop(dialogContext);
                              if (!mounted) return;
                              if (replace) {
                                _newGoldController.text =
                                    _formatTarget(provider.targets.newGoldTarget);
                                _usedGoldController.text =
                                    _formatTarget(provider.targets.usedGoldTarget);
                                _resetDayController.text = provider.targets.resetDay.toString();
                              }
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    replace
                                        ? 'Replaced data with $count entries'
                                        : 'Merged $count new entries',
                                  ),
                                  backgroundColor: AppTheme.primaryGold,
                                ),
                              );
                            } on FormatException {
                              if (dialogContext.mounted) {
                                setDialogState(() {
                                  isImporting = false;
                                  errorText = 'Invalid backup JSON format';
                                });
                              }
                            } catch (_) {
                              if (dialogContext.mounted) {
                                setDialogState(() {
                                  isImporting = false;
                                  errorText = 'Failed to save imported data';
                                });
                              }
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.obsidianDark,
                      foregroundColor: AppTheme.metallicGold,
                    ),
                    child: const Text('Import', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final targets = Provider.of<TargetProvider>(context).targets;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),
            // Title Header
            Text(
              'Settings',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: AppTheme.onSurfaceDark,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const Text(
              'Manage your monthly targets and reset cycle.',
              style: TextStyle(
                color: AppTheme.obsidianGrey,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 32),
            // Section: Monthly Targets
            Row(
              children: [
                const Icon(
                  Icons.track_changes,
                  size: 18,
                  color: AppTheme.primaryGold,
                ),
                const SizedBox(width: 8),
                Text(
                  'PERFORMANCE TARGETS',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppTheme.primaryGold,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.outlineVariantGold),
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
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.metallicGold.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.track_changes,
                          color: AppTheme.primaryGold,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Monthly Configuration',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            'Target volume in grams',
                            style: TextStyle(
                              color: AppTheme.obsidianGrey,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  // New Gold Target Input
                  TextField(
                    controller: _newGoldController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textInputAction: TextInputAction.next,
                    onChanged: (_) {
                      if (_newGoldError != null) setState(() => _newGoldError = null);
                    },
                    style: AppTheme.dataDisplay(color: AppTheme.onSurfaceDark),
                    decoration: InputDecoration(
                      labelText: 'New Gold Target (g)',
                      errorText: _newGoldError,
                      fillColor: AppTheme.surfaceContainerLowest,
                      suffixIcon: const Icon(Icons.history_edu, color: AppTheme.outlineVariantGold),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Used Gold Target Input
                  TextField(
                    controller: _usedGoldController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textInputAction: TextInputAction.next,
                    onChanged: (_) {
                      if (_usedGoldError != null) setState(() => _usedGoldError = null);
                    },
                    style: AppTheme.dataDisplay(color: AppTheme.onSurfaceDark),
                    decoration: InputDecoration(
                      labelText: 'Used Gold Target (g)',
                      errorText: _usedGoldError,
                      fillColor: AppTheme.surfaceContainerLowest,
                      suffixIcon: const Icon(Icons.recycling, color: AppTheme.outlineVariantGold),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Reset Day Input
                  TextField(
                    controller: _resetDayController,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) {
                      if (_resetDayError != null) setState(() => _resetDayError = null);
                    },
                    style: AppTheme.dataDisplay(color: AppTheme.onSurfaceDark),
                    decoration: InputDecoration(
                      labelText: 'Target Reset Day of Month (1-31)',
                      helperText:
                          'Cycle resets on this day each month. Days exceeding the month length clamp automatically.',
                      helperMaxLines: 2,
                      errorText: _resetDayError,
                      fillColor: AppTheme.surfaceContainerLowest,
                      suffixIcon: const Icon(Icons.calendar_month, color: AppTheme.outlineVariantGold),
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Update Targets button
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _saveTargets,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.obsidianDark,
                        foregroundColor: AppTheme.metallicGold,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      icon: const Icon(Icons.save, size: 18),
                      label: const Text(
                        'Update Targets',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            // Section: Preferences
            Row(
              children: [
                const Icon(
                  Icons.tune,
                  size: 18,
                  color: AppTheme.primaryGold,
                ),
                const SizedBox(width: 8),
                Text(
                  'PREFERENCES',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppTheme.primaryGold,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.outlineVariantGold),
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
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Dismiss Keyboard After Entry',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    subtitle: const Text(
                      'Hide keyboard automatically after adding a weight',
                      style: TextStyle(color: AppTheme.obsidianGrey, fontSize: 12),
                    ),
                    activeThumbColor: AppTheme.primaryGold,
                    value: targets.dismissKeyboardOnSubmit,
                    onChanged: (value) => _updatePreference(dismissKeyboardOnSubmit: value),
                  ),
                  const Divider(height: 24, color: AppTheme.surfaceContainer),
                  Text(
                    '"THIS MONTH" FILTER',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppTheme.obsidianGrey,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment<bool>(
                          value: false,
                          label: Text('Calendar Month', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                        ButtonSegment<bool>(
                          value: true,
                          label: Text('Target Cycle', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ],
                      selected: {targets.useCycleForThisMonth},
                      onSelectionChanged: (selection) =>
                          _updatePreference(useCycleForThisMonth: selection.first),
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
                ],
              ),
            ),
            const SizedBox(height: 32),
            // Section: Data Backup
            Row(
              children: [
                const Icon(
                  Icons.backup,
                  size: 18,
                  color: AppTheme.primaryGold,
                ),
                const SizedBox(width: 8),
                Text(
                  'DATA BACKUP',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppTheme.primaryGold,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.outlineVariantGold),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.obsidianDark.withValues(alpha: 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Move entries between devices or keep a copy of your data as JSON.',
                    style: TextStyle(color: AppTheme.obsidianGrey, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: OutlinedButton.icon(
                            onPressed: _exportBackup,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.primaryGold,
                              side: const BorderSide(color: AppTheme.outlineVariantGold),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            icon: const Icon(Icons.copy, size: 18),
                            label: const Text(
                              'Export',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: ElevatedButton.icon(
                            onPressed: _showImportDialog,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.obsidianDark,
                              foregroundColor: AppTheme.metallicGold,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            icon: const Icon(Icons.download, size: 18),
                            label: const Text(
                              'Import',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            // Section: App Updates
            Row(
              children: [
                const Icon(
                  Icons.system_update,
                  size: 18,
                  color: AppTheme.primaryGold,
                ),
                const SizedBox(width: 8),
                Text(
                  'APP UPDATES',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppTheme.primaryGold,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.outlineVariantGold),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.obsidianDark.withValues(alpha: 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.metallicGold.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.system_update,
                          color: AppTheme.primaryGold,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Eltarget Updates',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              'Current version: v$_appVersion',
                              style: const TextStyle(
                                color: AppTheme.obsidianGrey,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: _checkingUpdate ? null : _checkForUpdates,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primaryGold,
                        side: const BorderSide(color: AppTheme.outlineVariantGold),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      icon: _checkingUpdate
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppTheme.primaryGold,
                              ),
                            )
                          : const Icon(Icons.refresh, size: 18),
                      label: Text(
                        _checkingUpdate ? 'Checking…' : 'Check for Updates',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Center(
                child: Text(
                  'ELTARGET V$_appVersion',
                  style: const TextStyle(
                    color: AppTheme.obsidianGrey,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
