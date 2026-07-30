import 'package:flutter_test/flutter_test.dart';

import 'package:ens_owner_app/core/updates/app_update_checker.dart';
import 'package:ens_owner_app/core/updates/app_version_info.dart';
import 'package:ens_owner_app/core/updates/semver.dart';

FlutterAppVersion v(String version, [String build = '0']) =>
    FlutterAppVersion.fromPackageInfo(version: version, buildNumber: build);

void main() {
  group('compareSemver (versionName only)', () {
    test('orders major/minor/patch', () {
      expect(compareSemver('1.0.0', '1.0.1'), lessThan(0));
      expect(compareSemver('1.2.0', '1.1.9'), greaterThan(0));
      expect(compareSemver('2.0.0', '1.9.9'), greaterThan(0));
      expect(compareSemver('1.0.0', '1.0.0'), 0);
    });

    test('ignores build metadata for name-only compare', () {
      expect(compareSemver('1.0.0+2', '1.0.0'), 0);
    });
  });

  group('compareFlutterAppVersion', () {
    test('1.0.0+3 versus 1.0.0+4', () {
      expect(
        compareFlutterAppVersionStrings('1.0.0+3', '1.0.0+4'),
        lessThan(0),
      );
      expect(
        compareFlutterAppVersionStrings('1.0.0+4', '1.0.0+3'),
        greaterThan(0),
      );
    });

    test('1.0.0+4 versus 1.0.0+4', () {
      expect(compareFlutterAppVersionStrings('1.0.0+4', '1.0.0+4'), 0);
    });

    test('1.0.1+1 versus 1.0.0+99 (name wins over build)', () {
      expect(
        compareFlutterAppVersionStrings('1.0.1+1', '1.0.0+99'),
        greaterThan(0),
      );
      expect(
        compareFlutterAppVersionStrings('1.0.0+99', '1.0.1+1'),
        lessThan(0),
      );
    });

    test('installed newer than remote', () {
      expect(
        compareFlutterAppVersionStrings('1.0.2+1', '1.0.1+9'),
        greaterThan(0),
      );
      expect(
        compareFlutterAppVersionStrings('1.0.0+10', '1.0.0+4'),
        greaterThan(0),
      );
    });

    test('remote version without build number treats build as 0', () {
      expect(FlutterAppVersion.parse('1.0.1').buildNumber, 0);
      expect(
        compareFlutterAppVersionStrings('1.0.0+1', '1.0.0'),
        greaterThan(0),
      );
      expect(compareFlutterAppVersionStrings('1.0.0', '1.0.0+0'), 0);
      expect(
        compareFlutterAppVersionStrings('1.0.0', '1.0.1'),
        lessThan(0),
      );
    });

    test('invalid version strings are safe', () {
      expect(FlutterAppVersion.parse('').nameParts, [0]);
      expect(FlutterAppVersion.parse('').buildNumber, 0);
      expect(FlutterAppVersion.parse('abc').nameParts, [0]);
      expect(FlutterAppVersion.parse('1.0.0+abc').buildNumber, 0);
      expect(FlutterAppVersion.parse('1.0.0+').buildNumber, 0);
      expect(
        compareFlutterAppVersionStrings('!!!', '0.0.0'),
        0,
      );
      expect(
        () => compareFlutterAppVersionStrings('1.x.y+z', '2.0.0'),
        returnsNormally,
      );
    });

    test('fromPackageInfo uses separate buildNumber', () {
      final installed = FlutterAppVersion.fromPackageInfo(
        version: '1.0.0',
        buildNumber: '3',
      );
      final remote = FlutterAppVersion.parse('1.0.0+4');
      expect(isFlutterAppVersionLess(installed, remote), isTrue);
      expect(installed.buildNumber, 3);
    });
  });

  group('resolveUpdateKind', () {
    const remotePlain = AppVersionInfo(
      latestVersion: '1.0.1',
      minimumVersion: '1.0.0',
      forceUpdate: false,
      storeUrl: 'https://example.com',
      releaseNotes: [],
    );

    test('force when below minimum version/build', () {
      expect(
        AppUpdateChecker.resolveUpdateKind(
          installed: v('0.9.0', '1'),
          remote: remotePlain,
        ),
        AppUpdateKind.force,
      );
      expect(
        AppUpdateChecker.resolveUpdateKind(
          installed: v('1.0.0', '3'),
          remote: const AppVersionInfo(
            latestVersion: '1.0.0+4',
            minimumVersion: '1.0.0+4',
            forceUpdate: false,
            storeUrl: 'https://example.com',
            releaseNotes: [],
          ),
        ),
        AppUpdateKind.force,
      );
    });

    test('optional when below latest and forceUpdate false', () {
      expect(
        AppUpdateChecker.resolveUpdateKind(
          installed: v('1.0.0', '1'),
          remote: remotePlain,
        ),
        AppUpdateKind.optional,
      );
      expect(
        AppUpdateChecker.resolveUpdateKind(
          installed: v('1.0.0', '3'),
          remote: const AppVersionInfo(
            latestVersion: '1.0.0+4',
            minimumVersion: '1.0.0+1',
            forceUpdate: false,
            storeUrl: 'https://example.com',
            releaseNotes: [],
          ),
        ),
        AppUpdateKind.optional,
      );
    });

    test('force when below latest and forceUpdate true', () {
      expect(
        AppUpdateChecker.resolveUpdateKind(
          installed: v('1.0.0', '1'),
          remote: const AppVersionInfo(
            latestVersion: '1.0.1',
            minimumVersion: '1.0.0',
            forceUpdate: true,
            storeUrl: 'https://example.com',
            releaseNotes: const [],
          ),
        ),
        AppUpdateKind.force,
      );
      expect(
        AppUpdateChecker.resolveUpdateKind(
          installed: v('1.0.0', '3'),
          remote: const AppVersionInfo(
            latestVersion: '1.0.0+4',
            minimumVersion: '1.0.0+1',
            forceUpdate: true,
            storeUrl: 'https://example.com',
            releaseNotes: [],
          ),
        ),
        AppUpdateKind.force,
      );
    });

    test('none when equal to latest (including build)', () {
      expect(
        AppUpdateChecker.resolveUpdateKind(
          installed: v('1.0.1'),
          remote: remotePlain,
        ),
        AppUpdateKind.none,
      );
      expect(
        AppUpdateChecker.resolveUpdateKind(
          installed: v('1.0.0', '4'),
          remote: const AppVersionInfo(
            latestVersion: '1.0.0+4',
            minimumVersion: '1.0.0+4',
            forceUpdate: true,
            storeUrl: 'https://example.com',
            releaseNotes: [],
          ),
        ),
        AppUpdateKind.none,
      );
    });

    test('none when installed newer than remote', () {
      expect(
        AppUpdateChecker.resolveUpdateKind(
          installed: v('1.0.2', '1'),
          remote: remotePlain,
        ),
        AppUpdateKind.none,
      );
      expect(
        AppUpdateChecker.resolveUpdateKind(
          installed: v('1.0.0', '10'),
          remote: const AppVersionInfo(
            latestVersion: '1.0.0+4',
            minimumVersion: '1.0.0+1',
            forceUpdate: true,
            storeUrl: 'https://example.com',
            releaseNotes: [],
          ),
        ),
        AppUpdateKind.none,
      );
    });

    test('1.0.1+1 beats remote 1.0.0+99 for no-update', () {
      expect(
        AppUpdateChecker.resolveUpdateKind(
          installed: v('1.0.1', '1'),
          remote: const AppVersionInfo(
            latestVersion: '1.0.0+99',
            minimumVersion: '1.0.0+1',
            forceUpdate: true,
            storeUrl: 'https://example.com',
            releaseNotes: [],
          ),
        ),
        AppUpdateKind.none,
      );
    });
  });
}
