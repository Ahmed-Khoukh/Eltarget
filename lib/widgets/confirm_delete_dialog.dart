import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/gold_entry.dart';
import '../providers/target_provider.dart';
import '../theme/app_theme.dart';

Future<void> confirmDeleteEntry(BuildContext context, GoldEntry entry) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) {
      return AlertDialog(
        backgroundColor: AppTheme.surfaceContainerLowest,
        title: const Text(
          'Confirm Delete',
          style: TextStyle(
            color: AppTheme.obsidianDark,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Are you sure you want to delete this entry of ${entry.weight.toStringAsFixed(2)}g (${entry.isNewGold ? "New Gold" : "Used Gold"})?',
          style: const TextStyle(color: AppTheme.obsidianGrey),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppTheme.obsidianGrey),
            ),
          ),
          TextButton(
            onPressed: () async {
              final provider = Provider.of<TargetProvider>(context, listen: false);
              final messenger = ScaffoldMessenger.of(context);
              Navigator.pop(dialogContext);
              try {
                await provider.deleteEntry(entry.id);
                if (!context.mounted) return;
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Entry deleted'),
                    backgroundColor: AppTheme.obsidianGrey,
                  ),
                );
              } catch (_) {
                if (!context.mounted) return;
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Failed to delete entry. Please try again.'),
                    backgroundColor: Color(0xFFBA1A1A),
                  ),
                );
              }
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: Color(0xFFBA1A1A), fontWeight: FontWeight.bold),
            ),
          ),
        ],
      );
    },
  );
}
