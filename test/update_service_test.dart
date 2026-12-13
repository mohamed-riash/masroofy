import 'package:flutter_test/flutter_test.dart';
import 'package:masroofy/core/app_version.dart';
import 'package:masroofy/services/update_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Serves a fixed manifest instead of the network.
class _FakeUpdateService extends UpdateService {
  _FakeUpdateService(super.prefs, this.latest);

  final AppUpdate? latest;

  @override
  Future<AppUpdate?> fetchLatest() async => latest;
}

void main() {
  group('compareVersions', () {
    test('orders numerically, not as text', () {
      expect(compareVersions('2.1.10', '2.1.9'), greaterThan(0));
      expect(compareVersions('2.1.2', '2.2.0'), lessThan(0));
      expect(compareVersions('3.0.0', '2.9.9'), greaterThan(0));
    });

    test('treats missing parts as 0 and ignores build suffixes', () {
      expect(compareVersions('2.2', '2.2.0'), 0);
      expect(compareVersions('2.2.0+7', '2.2.0'), 0);
      expect(compareVersions(' 2.2.1 ', '2.2.0'), greaterThan(0));
    });
  });

  group('AppUpdate.fromJson', () {
    test('reads a full manifest', () {
      final u = AppUpdate.fromJson({
        'version': '9.0.0',
        'min_version': '1.0.0',
        'url': 'https://masroofyapp.web.app',
        'title': '9.0.0 — Big one',
        'notes': '- Things',
      })!;
      expect(u.version, '9.0.0');
      expect(u.isNewer, isTrue);
      expect(u.isRequired, isFalse);
      expect(u.title, '9.0.0 — Big one');
    });

    test('turns CHANGELOG markdown into plain text', () {
      const md = '### New\n- A Developer section at the bottom of Settings\n'
          '  with links.\n\n### Changed\n- The line reads "By M.Riash".';
      expect(
        AppUpdate.plainNotes(md),
        'New\n• A Developer section at the bottom of Settings with links.\n\n'
        'Changed\n• The line reads "By M.Riash".',
      );
    });

    test('rejects broken manifests', () {
      expect(AppUpdate.fromJson(null), isNull);
      expect(AppUpdate.fromJson('2.0.0'), isNull);
      expect(AppUpdate.fromJson({'version': '9.0.0'}), isNull);
      expect(
          AppUpdate.fromJson({'version': '', 'url': 'https://x.test'}), isNull);
      // Only https links are ever opened.
      expect(AppUpdate.fromJson({'version': '9.0.0', 'url': 'http://x.test'}),
          isNull);
    });

    test('is required only when this build is below min_version', () {
      AppUpdate withMin(String min) =>
          AppUpdate(version: '99.0.0', url: 'https://x.test', minVersion: min);
      expect(withMin('99.0.0').isRequired, isTrue);
      expect(withMin(kAppVersion).isRequired, isFalse);
      expect(withMin('').isRequired, isFalse);
    });

    test('the running version is not newer', () {
      expect(
          const AppUpdate(version: kAppVersion, url: 'https://x.test').isNewer,
          isFalse);
    });
  });

  group('pendingUpdate', () {
    const newer = AppUpdate(version: '99.0.0', url: 'https://x.test');
    final now = DateTime(2026, 12, 13, 12);

    Future<SharedPreferences> prefs() async {
      SharedPreferences.setMockInitialValues({});
      return SharedPreferences.getInstance();
    }

    test('offers a newer version and nothing when up to date', () async {
      final p = await prefs();
      expect(await _FakeUpdateService(p, newer).pendingUpdate(now: now), newer);
      expect(
          await _FakeUpdateService(
                  p, const AppUpdate(version: kAppVersion, url: 'https://x.test'))
              .pendingUpdate(now: now),
          isNull);
      expect(await _FakeUpdateService(p, null).pendingUpdate(now: now), isNull);
    });

    test('"Later" hides that version for a few days', () async {
      final service = _FakeUpdateService(await prefs(), newer);
      await service.snooze(newer, now: now);
      expect(await service.pendingUpdate(now: now.add(const Duration(days: 1))),
          isNull);
      expect(
          await service.pendingUpdate(
              now: now.add(UpdateService.snoozeFor + const Duration(hours: 1))),
          newer);
    });

    test('a snooze does not hide a later version or a required one', () async {
      final p = await prefs();
      await _FakeUpdateService(p, newer).snooze(newer, now: now);
      const later = AppUpdate(version: '99.1.0', url: 'https://x.test');
      expect(await _FakeUpdateService(p, later).pendingUpdate(now: now), later);
      const required = AppUpdate(
          version: '99.0.0', url: 'https://x.test', minVersion: '99.0.0');
      expect(await _FakeUpdateService(p, required).pendingUpdate(now: now),
          required);
    });
  });
}
