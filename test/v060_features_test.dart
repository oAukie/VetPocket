import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_pocket/services/update_service.dart';
import 'package:vet_pocket/state/app_state.dart';
import 'package:vet_pocket/theme/app_theme.dart';

void main() {
  group('v0.5.3-beta Adherence Streaks', () {
    test('counts consecutive days ending today or yesterday', () {
      final now = DateTime(2027, 1, 1, 10, 0);
      expect(
        AppState.computeStreakDays(activeDateKeys: const {}, nowOverride: now),
        0,
      );
      expect(
        AppState.computeStreakDays(
          activeDateKeys: {'2027-01-01', '2026-12-31', '2026-12-30'},
          nowOverride: now,
        ),
        3,
      );
      // Still counts if today has no log yet but yesterday did
      expect(
        AppState.computeStreakDays(
          activeDateKeys: {'2026-12-31', '2026-12-30'},
          nowOverride: now,
        ),
        2,
      );
      // Resets when both today and yesterday are empty
      expect(
        AppState.computeStreakDays(
          activeDateKeys: {'2026-12-29', '2026-12-28'},
          nowOverride: now,
        ),
        0,
      );
    });
  });

  group('v0.5.5-beta Dynamic Theme & Compact Density', () {
    test('applies seed override and compact visualDensity', () {
      final light = AppTheme.light(
        seedOverride: const Color(0xFFD9822B),
        compact: true,
      );
      expect(light.visualDensity, VisualDensity.compact);

      final dark = AppTheme.dark(
        seedOverride: const Color(0xFF8C6BB1),
        compact: false,
      );
      expect(dark.visualDensity, VisualDensity.standard);
    });
  });

  group('v0.6.0-beta Split arm64-v8a Updater Selection', () {
    test('prefers arm64-v8a APK when both split and universal exist', () {
      final update = UpdateService.pickNewestRelease(
        current: AppVersion.tryParse('0.5.0-beta')!,
        includePreReleases: true,
        releases: [
          {
            'tag_name': 'v0.6.0-beta',
            'name': 'VetPocket v0.6.0-beta',
            'body': 'Split APK build',
            'prerelease': true,
            'draft': false,
            'html_url': 'https://github.com/oAukie/VetPocket/releases/tag/v0.6.0-beta',
            'assets': [
              {
                'name': 'VetPocket-v0.6.0-beta.apk',
                'browser_download_url': 'https://example.com/universal.apk',
                'url': 'https://api.example.com/1',
                'size': 65000000,
              },
              {
                'name': 'VetPocket-v0.6.0-beta-arm64-v8a.apk',
                'browser_download_url': 'https://example.com/arm64.apk',
                'url': 'https://api.example.com/2',
                'size': 28000000,
              },
            ],
          },
        ],
      );
      expect(update, isNotNull);
      expect(update!.apkFileName, 'VetPocket-v0.6.0-beta-arm64-v8a.apk');
      expect(update.apkSizeBytes, 28000000);
      expect(
        AppVersion.tryParse('v0.6.0-beta')!
            .isNewerThan(AppVersion.tryParse('v0.5.0-beta')!),
        isTrue,
      );
    });
  });
}
