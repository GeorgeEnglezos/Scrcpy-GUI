import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_gui_prod/services/update_service.dart';

void main() {
  group('UpdateService Version Comparison', () {
    test('Standard versions: 1.6.0 > 1.5.0 should be true', () {
      expect(UpdateService.isVersionGreater('1.6.0', '1.5.0'), isTrue);
    });

    test('Same versions: 1.6.0 > 1.6.0 should be false', () {
      expect(UpdateService.isVersionGreater('1.6.0', '1.6.0'), isFalse);
    });

    test('Lower versions: 1.5.0 > 1.6.0 should be false', () {
      expect(UpdateService.isVersionGreater('1.5.0', '1.6.0'), isFalse);
    });

    test('Multi-digit parts: 1.10.0 > 1.9.0 should be true', () {
      expect(UpdateService.isVersionGreater('1.10.0', '1.9.0'), isTrue);
    });

    test('Major version bump: 2.0.0 > 1.9.9 should be true', () {
      expect(UpdateService.isVersionGreater('2.0.0', '1.9.9'), isTrue);
    });

    test('Stable vs RC: 1.6.0 > 1.6.0-rc.1 should be true', () {
      expect(UpdateService.isVersionGreater('1.6.0', '1.6.0-rc.1'), isTrue);
    });

    test('Stable vs older RC: 1.6.1 > 1.6.0-rc.1 should be true', () {
      expect(UpdateService.isVersionGreater('1.6.1', '1.6.0-rc.1'), isTrue);
    });

    test('RC vs RC: 1.6.0-rc.2 > 1.6.0-rc.1 should be true', () {
      expect(UpdateService.isVersionGreater('1.6.0-rc.2', '1.6.0-rc.1'), isTrue);
    });

    test('RC vs RC (lower): 1.6.0-rc.1 > 1.6.0-rc.2 should be false', () {
      expect(UpdateService.isVersionGreater('1.6.0-rc.1', '1.6.0-rc.2'), isFalse);
    });

    test('RC vs Stable: 1.6.0-rc.1 > 1.6.0 should be false', () {
      expect(UpdateService.isVersionGreater('1.6.0-rc.1', '1.6.0'), isFalse);
    });

    test('Nightly vs Stable: 1.6.1-nightly.20260301.1 > 1.6.0 should be true', () {
      expect(UpdateService.isVersionGreater('1.6.1-nightly.20260301.1', '1.6.0'), isTrue);
    });

    test('Nightly vs older Nightly: 1.6.1-nightly.20260301.1 > 1.6.1-nightly.20260228.1 should be true', () {
      expect(UpdateService.isVersionGreater('1.6.1-nightly.20260301.1', '1.6.1-nightly.20260228.1'), isTrue);
    });

    test('Stable vs same version Nightly: 1.6.1 > 1.6.1-nightly.20260301.1 should be true', () {
      expect(UpdateService.isVersionGreater('1.6.1', '1.6.1-nightly.20260301.1'), isTrue);
    });

    test('4-part tag vs 3-part app: 1.7.4.1 > 1.7.4 should be false', () {
      expect(UpdateService.isVersionGreater('1.7.4.1', '1.7.4'), isFalse);
    });

    test('Newer release vs 4-part tag: 1.7.5 > 1.7.4.1 should be true', () {
      expect(UpdateService.isVersionGreater('1.7.5', '1.7.4.1'), isTrue);
    });
  });

  UpdateService result({
    required String current,
    String stable = '1.0.0',
    String? nightly,
  }) {
    return UpdateService(
      hasUpdate: UpdateService.isVersionGreater(stable, current),
      latestVersion: stable,
      currentVersion: current,
      hasNightlyUpdate: nightly != null &&
          UpdateService.isVersionGreater(nightly, current) &&
          UpdateService.isVersionGreater(nightly, stable),
      nightlyInfo: nightly == null ? null : ReleaseInfo(version: nightly),
      stableInfo: ReleaseInfo(version: stable),
    );
  }

  group('UpdateService.shouldOffer', () {
    test('hides the version the user skipped', () {
      expect(result(current: '1.7.0', stable: '1.8.0').shouldOffer('1.8.0'),
          isFalse);
    });

    test('offers a newer version than the skipped one', () {
      expect(result(current: '1.7.0', stable: '1.8.1').shouldOffer('1.8.0'),
          isTrue);
    });

    test('offers nothing when up to date', () {
      expect(result(current: '1.8.0', stable: '1.8.0').shouldOffer(''),
          isFalse);
    });
  });

  group('UpdateService.channelUpdate', () {
    test('never offers a nightly to a stable build', () {
      final r = result(
        current: '1.7.0',
        stable: '1.7.0',
        nightly: '1.7.1-nightly.20260301.1',
      );
      expect(r.channelUpdate, isNull);
    });

    test('offers the newer stable to a stable build', () {
      expect(
        result(current: '1.7.0', stable: '1.8.0').channelUpdate?.version,
        '1.8.0',
      );
    });

    test('offers the newer nightly to a nightly build', () {
      final r = result(
        current: '1.7.1-nightly.20260301.1',
        stable: '1.7.0',
        nightly: '1.7.1-nightly.20260305.1',
      );
      expect(r.channelUpdate?.version, '1.7.1-nightly.20260305.1');
    });

    test('offers a newer stable to a nightly build with no newer nightly', () {
      final r = result(current: '1.7.1-nightly.20260301.1', stable: '1.7.1');
      expect(r.channelUpdate?.version, '1.7.1');
    });
  });

  group('UpdateService.resourcesBannerRelease', () {
    test('leaves a stable update to the app banner when it is on', () {
      final r = result(current: '1.7.0', stable: '1.8.0');
      expect(r.resourcesBannerRelease(startupCheckOn: true), isNull);
      expect(
        r.resourcesBannerRelease(startupCheckOn: false)?.version,
        '1.8.0',
      );
    });

    test('shows a nightly update even with the startup check on', () {
      final r = result(
        current: '1.7.1-nightly.20260301.1',
        stable: '1.7.0',
        nightly: '1.7.1-nightly.20260305.1',
      );
      expect(
        r.resourcesBannerRelease(startupCheckOn: true)?.version,
        '1.7.1-nightly.20260305.1',
      );
    });

    test('shows nothing when there is no update', () {
      final r = result(current: '1.8.0', stable: '1.8.0');
      expect(r.resourcesBannerRelease(startupCheckOn: false), isNull);
    });
  });
}
