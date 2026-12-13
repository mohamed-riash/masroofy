import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masroofy/app.dart';
import 'package:masroofy/core/developer.dart';
import 'package:masroofy/core/theme/app_colors.dart';
import 'package:masroofy/core/ui.dart';
import 'package:masroofy/core/utils/formatters.dart';
import 'package:masroofy/data/repositories/auth_repository.dart';
import 'package:masroofy/logic/finance/finance_cubit.dart';
import 'package:masroofy/logic/settings/settings_cubit.dart';
import 'package:masroofy/services/biometric_service.dart';
import 'package:masroofy/services/export_service.dart';
import 'package:masroofy/services/notification_service.dart';
import 'package:masroofy/ui/common/app_logo.dart';
import 'package:masroofy/ui/common/app_scope.dart';
import 'package:masroofy/ui/common/widgets.dart';
import 'package:masroofy/ui/planning/categories_screen.dart';
import 'package:masroofy/ui/settings/account_screen.dart';
import 'package:url_launcher/url_launcher.dart';

/// Shown in Settings; must match `version:` in pubspec.yaml
/// (test/app_version_test.dart checks it).
const String kAppVersion = '2.1.1';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final settings = context.settings;
    final cubit = context.read<SettingsCubit>();
    final auth = context.read<AuthRepository>();

    Future<void> toggleReminder(bool value, void Function(bool) apply) async {
      if (value) {
        final granted = await NotificationService.instance.requestPermission();
        if (!granted && context.mounted) {
          context.toast(s.notificationsDenied, error: true);
        }
      }
      apply(value);
    }

    return Scaffold(
      appBar: AppBar(title: Text(s.settings)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
        children: [
          SectionHeader(s.appearance),
          _Group(children: [
            _Tile(
              icon: Icons.palette_rounded,
              title: s.theme,
              trailing: SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
                segments: const [
                  ButtonSegment(
                      value: ThemeMode.light,
                      icon: Icon(Icons.light_mode_rounded)),
                  ButtonSegment(
                      value: ThemeMode.system,
                      icon: Icon(Icons.brightness_auto_rounded)),
                  ButtonSegment(
                      value: ThemeMode.dark,
                      icon: Icon(Icons.dark_mode_rounded)),
                ],
                selected: {settings.themeMode},
                onSelectionChanged: (v) => cubit.setThemeMode(v.first),
              ),
            ),
            _Tile(
              icon: Icons.translate_rounded,
              title: s.language,
              trailing: SegmentedButton<String>(
                showSelectedIcon: false,
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
                segments: const [
                  ButtonSegment(value: 'ar', label: Text('عربي')),
                  ButtonSegment(value: 'en', label: Text('EN')),
                ],
                selected: {settings.languageCode},
                onSelectionChanged: (v) => cubit.setLanguage(v.first),
              ),
            ),
            _Tile(
              icon: Icons.payments_rounded,
              title: s.currency,
              subtitle: s.currencyName(settings.currencyCode),
              trailing: DropdownButton<String>(
                value: settings.currencyCode,
                underline: const SizedBox.shrink(),
                borderRadius: BorderRadius.circular(16),
                items: [
                  for (final c in CurrencyInfo.supported)
                    DropdownMenuItem(
                      value: c.code,
                      child: Text(
                          '${c.code}  ${settings.isArabic ? c.symbolAr : c.symbolEn}'),
                    ),
                ],
                onChanged: (v) {
                  if (v != null) cubit.setCurrency(v);
                },
              ),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.visibility_off_rounded),
              title: Text(s.hideBalances),
              value: settings.hideAmounts,
              onChanged: (_) => cubit.toggleHideAmounts(),
            ),
          ]),
          SectionHeader(s.security),
          _Group(children: [
            SwitchListTile(
              secondary: const Icon(Icons.fingerprint_rounded),
              title: Text(s.biometricLock),
              subtitle: Text(s.biometricLockHint),
              value: settings.biometricLock,
              onChanged: (value) async {
                if (value) {
                  final service = BiometricService.instance;
                  if (!await service.isAvailable()) {
                    if (context.mounted) {
                      context.toast(s.biometricUnavailable, error: true);
                    }
                    return;
                  }
                  // Confirm the user can actually unlock before enabling.
                  if (!await service.authenticate(s.unlockReason)) return;
                }
                cubit.setBiometricLock(value);
              },
            ),
          ]),
          SectionHeader(s.notifications),
          _Group(children: [
            SwitchListTile(
              secondary: const Icon(Icons.notifications_active_rounded),
              title: Text(s.billReminders),
              subtitle: Text(s.billRemindersHint),
              value: settings.billReminders,
              onChanged: (v) => toggleReminder(v, cubit.setBillReminders),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.edit_calendar_rounded),
              title: Text(s.dailyReminder),
              subtitle: Text(s.dailyReminderHint),
              value: settings.dailyReminder,
              onChanged: (v) => toggleReminder(v, cubit.setDailyReminder),
            ),
          ]),
          SectionHeader(s.data),
          _Group(children: [
            _Tile(
              icon: Icons.category_rounded,
              title: s.categories,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CategoriesScreen()),
              ),
            ),
            _Tile(
              icon: Icons.table_view_rounded,
              title: s.exportCsv,
              onTap: () async {
                final data = context.read<FinanceCubit>().state;
                if (data.transactions.isEmpty) {
                  context.toast(s.nothingToExport);
                  return;
                }
                try {
                  await ExportService.shareCsv(data.transactions, data, s);
                } catch (_) {
                  if (context.mounted) context.toast(s.somethingWrong, error: true);
                }
              },
            ),
          ]),
          SectionHeader(s.account),
          _Group(children: [
            StreamBuilder<User?>(
              stream: auth.userChanges(),
              initialData: auth.currentUser,
              builder: (context, snap) {
                final user = snap.data;
                if (user == null) return const SizedBox.shrink();
                final name = user.displayName?.trim() ?? '';
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.gold,
                    foregroundColor: AppColors.primaryDark,
                    child: Text(initialsFor(name, user.email),
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                  title: Text(name.isEmpty ? (user.email ?? '') : name),
                  subtitle: Text(s.accountSettings),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AccountScreen()),
                  ),
                );
              },
            ),
            ListTile(
              leading: Icon(Icons.logout_rounded, color: context.colors.error),
              title: Text(s.logout,
                  style: TextStyle(color: context.colors.error)),
              onTap: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(s.logoutConfirm),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: Text(s.cancel)),
                      FilledButton(
                          style: FilledButton.styleFrom(
                              minimumSize: const Size(96, 44)),
                          onPressed: () => Navigator.pop(ctx, true),
                          child: Text(s.logout)),
                    ],
                  ),
                );
                if (ok == true && context.mounted) await signOut(context);
              },
            ),
          ]),
          SectionHeader(s.developer),
          _Group(children: [
            _LinkTile(
                icon: Icons.language_rounded,
                title: s.portfolio,
                subtitle: 'mohamed-portfolio-v10.vercel.app',
                url: Developer.portfolio),
            const _LinkTile(
                icon: Icons.code_rounded,
                title: 'GitHub',
                subtitle: 'mohamed-riash',
                url: Developer.github),
            const _LinkTile(
                icon: Icons.work_outline_rounded,
                title: 'LinkedIn',
                subtitle: 'mo7med-fayez',
                url: Developer.linkedin),
            const _LinkTile(
                icon: Icons.facebook_rounded,
                title: 'Facebook',
                subtitle: 'Mohamed Fayez',
                url: Developer.facebook),
            const _LinkTile(
                icon: Icons.camera_alt_outlined,
                title: 'Instagram',
                subtitle: '@8_mx7',
                url: Developer.instagram),
            const _LinkTile(
                icon: Icons.tiktok_rounded,
                title: 'TikTok',
                subtitle: '@mfs_f51',
                url: Developer.tiktok),
            _LinkTile(
                icon: Icons.mail_outline_rounded,
                title: s.emailMe,
                subtitle: Developer.email,
                url: 'mailto:${Developer.email}?subject=${Uri.encodeComponent(s.appName)}'),
          ]),
          const SizedBox(height: 28),
          const Center(child: AppLogo(size: 56)),
          const SizedBox(height: 8),
          Text('${s.appName} · ${s.version(kAppVersion)}',
              textAlign: TextAlign.center, style: context.text.labelLarge),
          Text(s.developedBy,
              textAlign: TextAlign.center,
              style: context.text.labelMedium
                  ?.copyWith(color: context.colors.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(children: children),
      );
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: trailing ??
          (onTap == null ? null : const Icon(Icons.chevron_right_rounded)),
      onTap: onTap,
    );
  }
}

/// Opens [url] outside the app (browser, LinkedIn app, mail app).
class _LinkTile extends StatelessWidget {
  const _LinkTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.url,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String url;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      // Handles and addresses read left to right but stay aligned with the
      // title, which sits on the right in Arabic.
      subtitle: Text(subtitle,
          textDirection: TextDirection.ltr,
          textAlign: Directionality.of(context) == TextDirection.rtl
              ? TextAlign.right
              : TextAlign.left),
      trailing: const Icon(Icons.arrow_outward_rounded, size: 20),
      onTap: () async {
        var opened = false;
        try {
          opened = await launchUrl(Uri.parse(url),
              mode: LaunchMode.externalApplication);
        } catch (_) {}
        if (!opened && context.mounted) {
          context.toast(context.s.couldNotOpenLink, error: true);
        }
      },
    );
  }
}
