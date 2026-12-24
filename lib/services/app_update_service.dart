import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';

class AppUpdateInfo {
  final String currentVersion;
  final String latestVersion;
  final String releaseNotes;
  final String downloadUrl;
  final String apkFileName;
  final int apkSizeBytes;

  const AppUpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.releaseNotes,
    required this.downloadUrl,
    required this.apkFileName,
    required this.apkSizeBytes,
  });
}

class AppUpdateService {
  static const String repoOwner = 'Ahmed-Khoukh';
  static const String repoName = 'Eltarget';
  static const String channelName = 'com.ahmedkhoukh.eltarget/updater';
  static const String allowedDownloadPrefix =
      'https://github.com/$repoOwner/$repoName/releases/download/';

  static final AppUpdateService instance = AppUpdateService();

  static const MethodChannel _channel = MethodChannel(channelName);

  String? _cachedVersion;
  List<String>? _cachedAbis;
  String? _cachedDir;

  /// Strips leading v/V, whitespace, +build, and -suffix (e.g. v1.2.1-debug+4 -> 1.2.1).
  static String normalizeVersion(String raw) {
    var v = raw.trim();
    if (v.startsWith('v') || v.startsWith('V')) {
      v = v.substring(1);
    }
    final plusIdx = v.indexOf('+');
    if (plusIdx != -1) v = v.substring(0, plusIdx);
    final dashIdx = v.indexOf('-');
    if (dashIdx != -1) v = v.substring(0, dashIdx);
    return v.trim();
  }

  /// Compares normalized dot-separated numeric versions (e.g. 1.10.0 > 1.9.0).
  static bool isNewerVersion(String current, String latest) {
    final cParts = normalizeVersion(current)
        .split('.')
        .map((s) => int.tryParse(s) ?? 0)
        .toList();
    final lParts = normalizeVersion(latest)
        .split('.')
        .map((s) => int.tryParse(s) ?? 0)
        .toList();
    final maxLen = cParts.length > lParts.length ? cParts.length : lParts.length;
    for (var i = 0; i < maxLen; i++) {
      final c = i < cParts.length ? cParts[i] : 0;
      final l = i < lParts.length ? lParts[i] : 0;
      if (l != c) return l > c;
    }
    return false;
  }

  /// Picks the first trusted .apk matching the device's preferred ABI, else universal fallback.
  static Map<String, dynamic>? selectApkAsset(
    List<Map<String, dynamic>> assets,
    List<String> supportedAbis,
  ) {
    final allowedLower = allowedDownloadPrefix.toLowerCase();
    final validApks = assets.where((asset) {
      final name = (asset['name'] as String? ?? '').toLowerCase();
      final url = asset['browser_download_url'] as String? ?? '';
      return name.endsWith('.apk') && url.toLowerCase().startsWith(allowedLower);
    }).toList();

    if (validApks.isEmpty) return null;

    for (final abi in supportedAbis) {
      final abiLower = abi.toLowerCase();
      for (final asset in validApks) {
        final name = (asset['name'] as String? ?? '').toLowerCase();
        if (name.contains(abiLower)) return asset;
      }
    }

    return validApks.first;
  }

  Future<void> _ensureAppInfo() async {
    if (_cachedVersion != null && _cachedAbis != null && _cachedDir != null) return;
    if (!Platform.isAndroid) {
      _cachedVersion = '0.0.0';
      _cachedAbis = const [];
      _cachedDir = '';
      return;
    }
    try {
      final info = await _channel.invokeMapMethod<String, dynamic>('getAppInfo');
      _cachedVersion = normalizeVersion(info?['versionName'] as String? ?? '0.0.0');
      _cachedAbis = (info?['supportedAbis'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [];
      _cachedDir = info?['cacheDir'] as String? ?? '';
    } catch (_) {
      _cachedVersion = '0.0.0';
      _cachedAbis = const [];
      _cachedDir = '';
    }
  }

  Future<String> getCurrentVersion() async {
    await _ensureAppInfo();
    return _cachedVersion ?? '0.0.0';
  }

  Future<AppUpdateInfo?> checkForUpdate({bool silent = true}) async {
    if (!Platform.isAndroid) return null;
    await _ensureAppInfo();
    final currentVersion = _cachedVersion ?? '0.0.0';
    final supportedAbis = _cachedAbis ?? const [];

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final uri = Uri.parse(
        'https://api.github.com/repos/$repoOwner/$repoName/releases/latest',
      );
      final req = await client.getUrl(uri).timeout(const Duration(seconds: 8));
      req.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      req.headers.set(HttpHeaders.userAgentHeader, 'Eltarget-Android');
      final res = await req.close().timeout(const Duration(seconds: 8));
      if (res.statusCode != HttpStatus.ok) {
        if (silent) return null;
        throw HttpException('GitHub returned HTTP ${res.statusCode}', uri: uri);
      }
      final body = await res.transform(utf8.decoder).join();
      final json = jsonDecode(body) as Map<String, dynamic>;
      final latestVersion = normalizeVersion(json['tag_name'] as String? ?? '');
      if (latestVersion.isEmpty || !isNewerVersion(currentVersion, latestVersion)) {
        return null;
      }

      final rawAssets = (json['assets'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .toList();
      final asset = selectApkAsset(rawAssets, supportedAbis);
      if (asset == null) return null;

      return AppUpdateInfo(
        currentVersion: currentVersion,
        latestVersion: latestVersion,
        releaseNotes: json['body'] as String? ?? '',
        downloadUrl: asset['browser_download_url'] as String,
        apkFileName: asset['name'] as String,
        apkSizeBytes: (asset['size'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      if (silent) return null;
      rethrow;
    } finally {
      client.close(force: true);
    }
  }

  Future<String> downloadApk(
    AppUpdateInfo info, {
    void Function(double? progress)? onProgress,
  }) async {
    if (!info.downloadUrl.toLowerCase().startsWith(allowedDownloadPrefix.toLowerCase())) {
      throw const FormatException('Untrusted update download URL');
    }
    await _ensureAppInfo();
    final cacheDir = _cachedDir ?? '';
    if (cacheDir.isEmpty) {
      throw const FileSystemException('Cache directory unavailable');
    }

    final updatesDir = Directory('$cacheDir/updates');
    if (!await updatesDir.exists()) {
      await updatesDir.create(recursive: true);
    }
    await for (final entity in updatesDir.list()) {
      if (entity is File && entity.path.contains('-update-') && entity.path.endsWith('.apk')) {
        try {
          await entity.delete();
        } catch (_) {}
      }
    }

    final safeVersion = info.latestVersion.replaceAll(RegExp(r'[^0-9.]'), '');
    final file = File(
      '${updatesDir.path}/eltarget-update-$safeVersion-${DateTime.now().millisecondsSinceEpoch}.apk',
    );
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    IOSink? sink;
    try {
      final req = await client.getUrl(Uri.parse(info.downloadUrl));
      req.headers.set(HttpHeaders.userAgentHeader, 'Eltarget-Android');
      final res = await req.close();
      if (res.statusCode != HttpStatus.ok) {
        throw HttpException('Download failed with HTTP ${res.statusCode}');
      }
      final total = res.contentLength > 0 ? res.contentLength : info.apkSizeBytes;
      var received = 0;
      sink = file.openWrite();
      await for (final chunk in res) {
        sink.add(chunk);
        received += chunk.length;
        onProgress?.call(total > 0 ? (received / total).clamp(0.0, 1.0) : null);
      }
      await sink.flush();
      await sink.close();
      sink = null;
      return file.path;
    } catch (_) {
      await sink?.close();
      if (await file.exists()) {
        try {
          await file.delete();
        } catch (_) {}
      }
      rethrow;
    } finally {
      client.close(force: true);
    }
  }

  Future<String> installApk(String filePath) async {
    final result = await _channel.invokeMethod<String>('installApk', {'filePath': filePath});
    return result ?? 'launched';
  }
}
