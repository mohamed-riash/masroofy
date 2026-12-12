import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_expense_tracker/core/theme/app_theme.dart';
import 'package:personal_expense_tracker/core/ui.dart';
import 'package:personal_expense_tracker/logic/settings/settings_cubit.dart';
import 'package:personal_expense_tracker/ui/auth/onboarding_screen.dart';
import 'package:personal_expense_tracker/ui/common/app_scope.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SettingsCubit> pumpOnboarding(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final cubit = SettingsCubit(prefs);
  await tester.pumpWidget(
    BlocProvider.value(
      value: cubit,
      child: BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, settings) => AppScope(
          settings: settings,
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Directionality(
              textDirection:
                  settings.isArabic ? TextDirection.rtl : TextDirection.ltr,
              child: const OnboardingScreen(),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return cubit;
}

void main() {
  testWidgets('defaults to Arabic and can be skipped', (tester) async {
    final cubit = await pumpOnboarding(tester);
    expect(find.text('مصروفي'), findsOneWidget);
    expect(find.text('تخطي'), findsOneWidget);

    await tester.tap(find.text('تخطي'));
    await tester.pump();
    expect(cubit.state.onboardingDone, isTrue);
  });

  testWidgets('walks through all pages to the start button', (tester) async {
    final cubit = await pumpOnboarding(tester);
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('التالي'));
    await tester.pumpAndSettle();

    expect(find.text('تخطي'), findsNothing);
    await tester.tap(find.text('يلا نبدأ'));
    await tester.pump();
    expect(cubit.state.onboardingDone, isTrue);
  });
}
