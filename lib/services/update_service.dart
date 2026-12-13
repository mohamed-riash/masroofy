import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:masroofy/core/app_version.dart';
import 'package:masroofy/core/l10n/strings.dart';
import 'package:masroofy/core/utils/error_reporter.dart';
import 'package:masroofy/logic/settings/settings_cubit.dart';
import 'package:masroofy/services/notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

/// The latest release as published by `tool/release.ps1` in version.json on
/// the download page.
class AppUpdate extends Equatable {
  const AppUpdate({
    required this.version,
    required this.url,
    this.minVersion = '',
    this.title = '',
    this.notes = '',
  });

  final String version;

  /// Page the user downloads the new APK from.
  final String url;

  /// Builds older than this must update before using the app.
  final String minVersion;

  /// CHANGELOG heading and section (English).
  final String title;
  final String notes;

  /// Newer than the running build.
  bool get isNewer => compareVersions(version, kAppVersion) > 0;

  /// The running build is below [minVersion].
  bool get isRequired =>
      minVersion.isNotEmpty && compareVersions(kAppVersion, minVersion) < 0;

  /// Returns null when [json] is not a usable release.
  static AppUpdate? fromJson(Object? json) {
    if (json is! Map) return null;
    final version = json['version'];
    final url = json['url'];
    if (version is! String || version.trim().isEmpty) return null;
    if (url is! String || !url.startsWith('https://')) return null;
    String text(Object? v) => v is String ? v.trim() : '';
    return AppUpdate(
      version: version.trim(),
      url: url,
      minVersion: text(json['min_version']),
      title: text(json['title']),
      notes: plainNotes(text(json['notes'])),
    );
  }

  /// CHANGELOG markdown as plain text: `### New` becomes `New`, `- item`
  /// becomes `• item`, and hard-wrapped lines are joined.
  static String plainNotes(String markdown) {
    final out = <String>[];
    for (final raw in markdown.split(RegExp(r'\r?\n'))) {
      final line = raw.trimRight();
      final trimmed = line.trimLeft();
      if (trimmed.isEmpty) {
        if (out.isNotEmpty && out.last.isNotEmpty) out.add('');
      } else if (trimmed.startsWith('#')) {
        out.add(trimmed.replaceFirst(RegExp(r'^#+\s*'), ''));
      } else if (trimmed.startsWith('- ') || trimmed.startsWith('* ')) {
        out.add('• ${trimmed.substring(2).trim()}');
      } else if (line.startsWith(' ') && out.isNotEmpty && out.last.isNotEmpty) {
        out[out.length - 1] = '${out.last} $trimmed';
      } else {
        out.add(trimmed);
      }
    }
    return out.join('\n').replaceAll('`', '').trim();
  }

  @override
  List<Object?> get props => [version, url, minVersion, title, notes];
}

/// Checks the download page for a newer release: in the app (a dialog) and,
/// on Android, in the background every few hours (a notification), so users
/// hear about updates even when they do not open the app.
class UpdateService {
  UpdateService(this._prefs, [Dio? dio])
      : _dio = dio ??
            Dio(BaseOptions(
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 10),
            ));

  final SharedPreferences _prefs;
  final Dio _dio;

  /// `--dart-define=UPDATE_MANIFEST_URL=http://10.0.2.2:8000/version.json`
  /// tries the update flow against a local file (debug builds allow
  /// cleartext to 10.0.2.2 only).
  static const manifestUrl = String.fromEnvironment(
    'UPDATE_MANIFEST_URL',
    defaultValue: 'https://masroofyapp.web.app/version.json',
  );

  /// "Later" hides the dialog for this long, per version.
  static const snoozeFor = Duration(days: 3);

  static const _kSnoozedVersion = 'update_snoozed_version';
  static const _kSnoozedAt = 'update_snoozed_at';
  static const _kNotifiedVersion = 'update_notified_version';

  static const _taskName = 'masroofy-update-check';

  /// The latest release, or null when offline or the manifest is broken.
  Future<AppUpdate?> fetchLatest() async {
    try {
      final res = await _dio.get<Object>(
        manifestUrl,
        options: Options(responseType: ResponseType.json),
      );
      return AppUpdate.fromJson(res.data);
    } catch (_) {
      return null;
    }
  }

  /// A newer release to offer now: none when up to date, or when the user
  /// chose "Later" for this version recently (required updates ignore that).
  Future<AppUpdate?> pendingUpdate({DateTime? now}) async {
    final update = await fetchLatest();
    if (update == null || !update.isNewer) return null;
    if (update.isRequired) return update;
    if (_prefs.getString(_kSnoozedVersion) == update.version) {
      final at = DateTime.tryParse(_prefs.getString(_kSnoozedAt) ?? '');
      if (at != null && (now ?? DateTime.now()).difference(at) < snoozeFor) {
        return null;
      }
    }
    return update;
  }

  Future<void> snooze(AppUpdate update, {DateTime? now}) async {
    await _prefs.setString(_kSnoozedVersion, update.version);
    await _prefs.setString(
        _kSnoozedAt, (now ?? DateTime.now()).toIso8601String());
  }

  /// The user already knows about [update]: skip its notification.
  Future<void> markSeen(AppUpdate update) =>
      _prefs.setString(_kNotifiedVersion, update.version);

  /// Background check: one notification per new version.
  Future<void> notifyIfNewer() async {
    final update = await fetchLatest();
    if (update == null || !update.isNewer) return;
    if (_prefs.getString(_kNotifiedVersion) == update.version) return;
    final s = S(_prefs.getString(SettingsCubit.languageKey) != 'en');
    await NotificationService.instance.showUpdate(
      title: s.updateNotificationTitle,
      body: s.updateNotificationBody(update.version),
      url: update.url,
      channelName: s.updateChannel,
    );
    await markSeen(update);
  }

  /// Starts the periodic background check (Android only; other platforms
  /// rely on the in-app check).
  static Future<void> scheduleBackgroundCheck() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await Workmanager().initialize(updateCheckDispatcher);
      await Workmanager().registerPeriodicTask(
        _taskName,
        _taskName,
        frequency: const Duration(hours: 12),
        initialDelay: const Duration(hours: 1),
        constraints: Constraints(networkType: NetworkType.connected),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      );
    } catch (e, st) {
      ErrorReporter.report(e, st, reason: 'Background update check unavailable');
    }
  }
}

/// Entry point of the background isolate started by WorkManager.
@pragma('vm:entry-point')
void updateCheckDispatcher() {
  Workmanager().executeTask((task, _) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await UpdateService(prefs).notifyIfNewer();
    } catch (_) {
      // Try again at the next period; never retry in a loop.
    }
    return true;
  });
}
