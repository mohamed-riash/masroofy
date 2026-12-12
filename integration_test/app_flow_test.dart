// End-to-end flows on a real device against the Firebase Local Emulator
// Suite — never production. Run with `tool/integration_test.ps1`, or:
//
//   firebase emulators:start --only auth,firestore
//   adb reverse tcp:9099 tcp:9099 && adb reverse tcp:8080 tcp:8080
//   flutter test integration_test --dart-define=USE_FIREBASE_EMULATOR=true

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:masroofy/app.dart';
import 'package:masroofy/bootstrap.dart';
import 'package:masroofy/core/l10n/strings.dart';
import 'package:masroofy/core/ui.dart';
import 'package:masroofy/data/models/models.dart';
import 'package:masroofy/data/repositories/finance_repository.dart';
import 'package:masroofy/domain/calculator.dart';
import 'package:masroofy/logic/finance/finance_cubit.dart';
import 'package:masroofy/ui/settings/account_screen.dart';
import 'package:masroofy/ui/shell/app_shell.dart';
import 'package:masroofy/ui/transactions/transaction_editor.dart';
import 'package:shared_preferences/shared_preferences.dart';

const s = S(false); // The tests run the app in English.

final runId = DateTime.now().millisecondsSinceEpoch;
final email = 'flow-$runId@masroofy.test';
final newEmail = 'moved-$runId@masroofy.test';
const password = 'first-pass-123';
const newPassword = 'second-pass-456';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  setUpAll(() async {
    if (!useFirebaseEmulator) {
      fail(
        'Refusing to run against production: pass '
        '--dart-define=USE_FIREBASE_EMULATOR=true',
      );
    }
    prefs = await bootstrap();
    await FirebaseAuth.instance.signOut();
    await prefs.clear();
    await prefs.setString('language', 'en');
    await prefs.setBool('onboarding_done', true);
    // Avoid the OS notification-permission dialog during the run.
    await prefs.setBool('bill_reminders', false);
  });

  testWidgets('sign up, then add an expense that reaches Firestore', (
    tester,
  ) async {
    await tester.pumpWidget(MasroofyApp(prefs: prefs));
    await pumpUntil(tester, find.text(s.welcomeBack));

    // Switch the form to sign-up and create the account.
    await tester.tap(find.widgetWithText(TextButton, s.signup));
    await pumpUntil(tester, find.widgetWithText(TextFormField, s.displayName));
    await tester.enterText(
      find.widgetWithText(TextFormField, s.displayName),
      'Flow Tester',
    );
    await tester.enterText(find.widgetWithText(TextFormField, s.email), email);
    await tester.enterText(
      find.widgetWithText(TextFormField, s.password),
      password,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, s.confirmPassword),
      password,
    );
    await tester.tap(find.widgetWithText(FilledButton, s.signup));

    await pumpUntil(tester, find.byType(AppShell), timeout: 40);
    final user = FirebaseAuth.instance.currentUser!;
    expect(user.email, email);
    // The display name is saved just after the account is created.
    await eventually(() async {
      await FirebaseAuth.instance.currentUser!.reload();
      return FirebaseAuth.instance.currentUser!.displayName == 'Flow Tester';
    });

    // Add a 125 expense in "Food & Dining" with the keypad.
    await pumpUntil(tester, find.byTooltip(s.newTransaction));
    await tester.tap(find.byTooltip(s.newTransaction));
    await pumpUntil(tester, find.byType(TransactionEditor));

    // Hammering the keypad with huge numbers must neither crash nor go past
    // the maximum amount; the app says why the key did nothing.
    Future<void> press(String key, [int times = 1]) async {
      for (var i = 0; i < times; i++) {
        await tester.tap(find.byKey(ValueKey('keypad-$key')));
        await tester.pump();
      }
    }

    await press('9', 12);
    expect(find.textContaining('The maximum amount is'), findsOneWidget);
    for (var i = 0; i < 6; i++) {
      await press(Calculator.times);
      await press('9', 10);
    }
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    expect(find.textContaining('999,999,999'), findsWidgets);
    await press('⌫', Calculator.maxLength + 2);
    expect(find.textContaining('The maximum amount is'), findsNothing);

    for (final key in ['1', '2', '5']) {
      await tester.tap(find.byKey(ValueKey('keypad-$key')));
      await tester.pump();
    }
    await tester.tap(find.text('Food & Dining'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('keypad-save')));
    await pumpUntil(tester, find.text(s.transactionSaved));

    final state = tester
        .element(find.byType(AppShell))
        .read<FinanceCubit>()
        .state;
    final saved = state.transactions.singleWhere((t) => t.amount == 125);
    expect(saved.type, TxType.expense);
    expect(saved.categoryId, 'food');

    // The write must actually land on the server, not just the local cache.
    await eventually(() async {
      final doc = await FirebaseFirestore.instance
          .collection('users/${user.uid}/${FinanceRepository.transactionsCol}')
          .doc(saved.id)
          .get(const GetOptions(source: Source.server));
      return doc.exists && doc.data()!['amount'] == 125;
    });
  });

  testWidgets('account: rename, change password and email, delete', (
    tester,
  ) async {
    await tester.pumpWidget(MasroofyApp(prefs: prefs));
    await pumpUntil(tester, find.byType(AppShell), timeout: 40);
    final uid = FirebaseAuth.instance.currentUser!.uid;

    // More → profile card → Account settings.
    await tester.tap(find.text(s.more));
    await pumpUntil(tester, find.text(s.accountSettings));
    await tester.tap(find.text(s.accountSettings));
    await pumpUntil(tester, find.byType(AccountScreen));

    // ---- Rename
    await tester.tap(find.text(s.editName));
    await pumpUntil(tester, find.widgetWithText(TextFormField, s.displayName));
    await tester.enterText(
      find.widgetWithText(TextFormField, s.displayName),
      'Renamed Tester',
    );
    await tester.tap(sheetButton(s.save));
    await pumpUntil(tester, find.text(s.nameUpdated));
    expect(FirebaseAuth.instance.currentUser!.displayName, 'Renamed Tester');
    await pumpUntil(tester, find.text('Renamed Tester'));

    // ---- Change password: a wrong current password is reported inline…
    await openAccountTile(tester, s.changePassword);
    await fillPasswordSheet(tester, current: 'not-my-password');
    await pumpUntil(tester, find.text(s.wrongPassword));

    // …and the right one works.
    await fillPasswordSheet(tester, current: password);
    await pumpUntil(tester, find.text(s.passwordChanged));
    await FirebaseAuth.instance.currentUser!.reauthenticateWithCredential(
      EmailAuthProvider.credential(email: email, password: newPassword),
    );

    // ---- Change email (sends a verification link to the new address).
    await openAccountTile(tester, s.changeEmail);
    await tester.enterText(
      find.widgetWithText(TextFormField, s.newEmail),
      newEmail,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, s.currentPassword),
      newPassword,
    );
    await tester.tap(sheetButton(s.sendLink));
    await pumpUntil(tester, find.text(s.emailChangeSent(newEmail)));

    // ---- Delete the account and every document it owns.
    await openAccountTile(tester, s.deleteAccount);
    await tester.enterText(
      find.widgetWithText(TextFormField, s.typePasswordToConfirm),
      newPassword,
    );
    await tester.tap(sheetButton(s.deleteForever));
    await pumpUntil(tester, find.text(s.welcomeBack), timeout: 40);

    expect(FirebaseAuth.instance.currentUser, isNull);
    // Nothing of the user may survive. The emulator's admin view ("Bearer
    // owner") bypasses the security rules that now hide the data.
    for (final col in [...FinanceRepository.allCollections, '']) {
      final res = await Dio().get<Map<String, dynamic>>(
        'http://$firebaseEmulatorHost:8080/v1/projects/'
        '${Firebase.app().options.projectId}/databases/(default)/documents/'
        'users/$uid${col.isEmpty ? '' : '/$col'}',
        options: Options(
          headers: {'Authorization': 'Bearer owner'},
          validateStatus: (_) => true,
        ),
      );
      if (col.isEmpty) {
        expect(res.statusCode, 404, reason: 'user document still exists');
      } else {
        expect(res.data?['documents'], isNull, reason: '$col not wiped');
      }
    }
  });
}

// -----------------------------------------------------------------------------
// Helpers
// -----------------------------------------------------------------------------

/// Pumps frames until [finder] matches (animations, network and streams mean
/// `pumpAndSettle` may never settle).
Future<void> pumpUntil(
  WidgetTester tester,
  Finder finder, {
  int timeout = 20,
}) async {
  final end = DateTime.now().add(Duration(seconds: timeout));
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) return;
  }
  // Show what *is* on screen (e.g. an error toast) to make failures obvious.
  final visible = find
      .byType(Text)
      .evaluate()
      .map((e) => (e.widget as Text).data)
      .whereType<String>()
      .where((t) => t.trim().isNotEmpty)
      .toSet()
      .join(' | ');
  throw TestFailure(
    'Timed out after ${timeout}s waiting for $finder\nOn screen: $visible',
  );
}

/// Retries [check] until it returns true.
Future<void> eventually(
  Future<bool> Function() check, {
  int timeout = 20,
}) async {
  final end = DateTime.now().add(Duration(seconds: timeout));
  while (DateTime.now().isBefore(end)) {
    if (await check()) return;
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }
  throw TestFailure('Condition not met within ${timeout}s');
}

Future<void> openAccountTile(WidgetTester tester, String title) async {
  final tile = find.text(title);
  await tester.scrollUntilVisible(
    tile,
    200,
    scrollable: find
        .descendant(
          of: find.byType(AccountScreen),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.tap(tile);
  await pumpUntil(tester, find.byType(BottomSheet));
}

/// The submit button of the open bottom sheet (screens behind it may show
/// buttons with the same label).
Finder sheetButton(String label) => find.descendant(
      of: find.byType(BottomSheet),
      matching: find.widgetWithText(FilledButton, label),
    );

Future<void> fillPasswordSheet(
  WidgetTester tester, {
  required String current,
}) async {
  await tester.enterText(
    find.widgetWithText(TextFormField, s.currentPassword),
    current,
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, s.newPassword),
    newPassword,
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, s.confirmNewPassword),
    newPassword,
  );
  await tester.tap(sheetButton(s.save));
  await tester.pump();
}
