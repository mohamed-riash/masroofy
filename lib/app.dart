import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:masroofy/core/theme/app_theme.dart';
import 'package:masroofy/core/ui.dart';
import 'package:masroofy/data/repositories/auth_repository.dart';
import 'package:masroofy/data/repositories/finance_repository.dart';
import 'package:masroofy/data/repositories/rates_repository.dart';
import 'package:masroofy/logic/finance/finance_cubit.dart';
import 'package:masroofy/logic/rates/rates_cubit.dart';
import 'package:masroofy/logic/settings/settings_cubit.dart';
import 'package:masroofy/services/notification_service.dart';
import 'package:masroofy/services/update_service.dart';
import 'package:masroofy/ui/auth/auth_screen.dart';
import 'package:masroofy/ui/auth/onboarding_screen.dart';
import 'package:masroofy/ui/common/app_logo.dart';
import 'package:masroofy/ui/common/app_scope.dart';
import 'package:masroofy/ui/shell/app_shell.dart';
import 'package:masroofy/ui/shell/lock_gate.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MasroofyApp extends StatelessWidget {
  const MasroofyApp({super.key, required this.prefs});

  final SharedPreferences prefs;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider(create: (_) => AuthRepository()),
        RepositoryProvider(create: (_) => RatesRepository(prefs)),
        RepositoryProvider(create: (_) => UpdateService(prefs)),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => SettingsCubit(prefs)),
          BlocProvider(
            create: (ctx) => RatesCubit(ctx.read<RatesRepository>()),
          ),
        ],
        child: BlocBuilder<SettingsCubit, SettingsState>(
          builder: (context, settings) => AppScope(
            settings: settings,
            child: const _AuthGate(),
          ),
        ),
      ),
    );
  }
}

/// Picks onboarding, sign-in or the main app from the auth state.
///
/// Per-user state ([FinanceCubit]) sits *above* its MaterialApp so pushed
/// routes and dialogs can read it, and is rebuilt for each user.
class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthRepository>();
    return StreamBuilder<User?>(
      stream: auth.authStateChanges(),
      initialData: auth.currentUser,
      builder: (context, snap) {
        final user = snap.data;
        final settings = context.settings;
        if (user == null) {
          return _App(
            key: ValueKey('guest-${settings.onboardingDone}'),
            home: settings.onboardingDone
                ? const AuthScreen()
                : const OnboardingScreen(),
          );
        }
        return BlocProvider(
          key: ValueKey(user.uid),
          create: (_) => FinanceCubit(FinanceRepository(user.uid)),
          child: _App(
            key: ValueKey('user-${user.uid}'),
            home: const LockGate(child: AppShell()),
          ),
        );
      },
    );
  }
}

class _App extends StatelessWidget {
  const _App({super.key, required this.home});

  final Widget home;

  @override
  Widget build(BuildContext context) {
    final settings = context.settings;
    return MaterialApp(
      title: context.s.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings.themeMode,
      locale: settings.locale,
      supportedLocales: const [Locale('ar'), Locale('en')],
      // These match the SDK Material classes used app-wide (see core/ui.dart).
      localizationsDelegates: const [
        // ignore: deprecated_member_use
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        // ignore: deprecated_member_use
        GlobalCupertinoLocalizations.delegate,
      ],
      home: home,
    );
  }
}

/// Signs out and clears device-only state tied to the account.
Future<void> signOut(BuildContext context) async {
  await NotificationService.instance.cancelAll();
  if (!context.mounted) return;
  await context.read<AuthRepository>().signOut();
}

/// Shown while something global loads.
class SplashView extends StatelessWidget {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: AppLogo(size: 96)));
}
