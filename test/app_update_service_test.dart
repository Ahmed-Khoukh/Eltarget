import 'package:flutter_test/flutter_test.dart';
import 'package:eltarget/services/app_update_service.dart';

void main() {
  group('AppUpdateService helpers', () {
    test('normalizeVersion strips v prefix, build number, and suffix', () {
      expect(AppUpdateService.normalizeVersion('v1.2.1'), '1.2.1');
      expect(AppUpdateService.normalizeVersion('V2.0.0'), '2.0.0');
      expect(AppUpdateService.normalizeVersion('1.2.1-debug'), '1.2.1');
      expect(AppUpdateService.normalizeVersion('1.2.1+4'), '1.2.1');
      expect(AppUpdateService.normalizeVersion(' v1.3.0-beta+12 '), '1.3.0');
    });

    test('isNewerVersion compares numeric segments properly', () {
      expect(AppUpdateService.isNewerVersion('1.0.0', '1.0.1'), true);
      expect(AppUpdateService.isNewerVersion('1.0.0', '1.1.0'), true);
      expect(AppUpdateService.isNewerVersion('1.0.0', '2.0.0'), true);
      expect(AppUpdateService.isNewerVersion('1.9.0', '1.10.0'), true);
      expect(AppUpdateService.isNewerVersion('1.2.0', '1.2.0'), false);
      expect(AppUpdateService.isNewerVersion('1.2.1', '1.2.0'), false);
      expect(AppUpdateService.isNewerVersion('1.2.0-debug', '1.2.1'), true);
      expect(AppUpdateService.isNewerVersion('1.2.0-debug', '1.2.0'), false);
    });

    test('selectApkAsset prefers matching ABI, falls back to universal, rejects untrusted URLs', () {
      const prefix = AppUpdateService.allowedDownloadPrefix;
      final assets = [
        {
          'name': 'app-armeabi-v7a-release.apk',
          'browser_download_url': '${prefix}v1.1.0/app-armeabi-v7a-release.apk',
        },
        {
          'name': 'app-arm64-v8a-release.apk',
          'browser_download_url': '${prefix}v1.1.0/app-arm64-v8a-release.apk',
        },
        {
          'name': 'evil-arm64-v8a.apk',
          'browser_download_url': 'https://evil.example/evil-arm64-v8a.apk',
        },
      ];

      expect(
        AppUpdateService.selectApkAsset(assets, ['arm64-v8a', 'armeabi-v7a'])?['name'],
        'app-arm64-v8a-release.apk',
      );
      expect(
        AppUpdateService.selectApkAsset(assets, ['x86_64'])?['name'],
        'app-armeabi-v7a-release.apk',
      );
      expect(
        AppUpdateService.selectApkAsset([assets[2]], ['arm64-v8a']),
        isNull,
      );
    });
  });
}
