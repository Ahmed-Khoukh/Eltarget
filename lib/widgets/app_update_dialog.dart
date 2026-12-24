import 'package:flutter/material.dart';
import '../services/app_update_service.dart';
import '../theme/app_theme.dart';

Future<void> showAppUpdateDialog(BuildContext context, AppUpdateInfo info) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => _AppUpdateDialog(info: info),
  );
}

class _AppUpdateDialog extends StatefulWidget {
  final AppUpdateInfo info;
  const _AppUpdateDialog({required this.info});

  @override
  State<_AppUpdateDialog> createState() => _AppUpdateDialogState();
}

class _AppUpdateDialogState extends State<_AppUpdateDialog> {
  bool _isDownloading = false;
  double? _progress;
  String? _downloadedPath;
  String? _statusMessage;
  bool _isError = false;

  Future<void> _handleUpdate() async {
    if (_isDownloading) return;
    setState(() {
      _isError = false;
      _statusMessage = null;
    });

    try {
      String path;
      if (_downloadedPath != null) {
        path = _downloadedPath!;
      } else {
        setState(() {
          _isDownloading = true;
          _progress = null;
        });
        path = await AppUpdateService.instance.downloadApk(
          widget.info,
          onProgress: (p) {
            if (mounted) setState(() => _progress = p);
          },
        );
        if (!mounted) return;
        setState(() {
          _isDownloading = false;
          _downloadedPath = path;
        });
      }

      final result = await AppUpdateService.instance.installApk(path);
      if (!mounted) return;
      if (result == 'needs_permission') {
        setState(() {
          _statusMessage =
              'Allow installing unknown apps for Eltarget in Settings, then tap Update Now again.';
        });
      } else {
        Navigator.pop(dialogContext);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isDownloading = false;
        _isError = true;
        _statusMessage = 'Failed to download or launch the update. Please try again.';
      });
    }
  }

  BuildContext get dialogContext => context;

  @override
  Widget build(BuildContext context) {
    final cleanedNotes = widget.info.releaseNotes
        .replaceAll(RegExp(r'[#*`]+'), '')
        .trim();

    return PopScope(
      canPop: !_isDownloading,
      child: AlertDialog(
        backgroundColor: AppTheme.surfaceContainerLowest,
        title: const Row(
          children: [
            Icon(Icons.system_update, color: AppTheme.primaryGold),
            SizedBox(width: 8),
            Text(
              'Update Available',
              style: TextStyle(
                color: AppTheme.obsidianDark,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.outlineVariantGold),
                ),
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    'v${widget.info.currentVersion} → v${widget.info.latestVersion}',
                    style: AppTheme.dataDisplay(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryGold,
                    ),
                  ),
                ),
              ),
              if (cleanedNotes.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  cleanedNotes,
                  style: const TextStyle(color: AppTheme.obsidianGrey, fontSize: 13),
                ),
              ],
              if (_isDownloading) ...[
                const SizedBox(height: 16),
                LinearProgressIndicator(
                  value: _progress,
                  color: AppTheme.primaryGold,
                  backgroundColor: AppTheme.surfaceContainer,
                ),
                const SizedBox(height: 6),
                Text(
                  _progress != null
                      ? 'Downloading update… ${(_progress! * 100).round()}%'
                      : 'Downloading update…',
                  style: const TextStyle(color: AppTheme.obsidianGrey, fontSize: 12),
                ),
              ],
              if (_statusMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  _statusMessage!,
                  style: TextStyle(
                    color: _isError ? const Color(0xFFBA1A1A) : AppTheme.primaryGold,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isDownloading ? null : () => Navigator.pop(context),
            child: const Text(
              'Later',
              style: TextStyle(color: AppTheme.obsidianGrey),
            ),
          ),
          ElevatedButton(
            onPressed: _isDownloading ? null : _handleUpdate,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.obsidianDark,
              foregroundColor: AppTheme.metallicGold,
            ),
            child: const Text(
              'Update Now',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
