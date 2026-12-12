# مصروفي · Masroofy

A smart, bilingual (Arabic / English) personal finance app built with **Flutter**, **Cubit** and **Firebase** — designed around how people in Egypt and the Arab world actually handle money: cash and wallets, جمعيات, debts with friends, Ramadan budgets, gold prices and bank SMS.

> تطبيق مصاريف ذكي بالعربي والإنجليزي: سجّل بصوتك أو بجملة، الصق رسالة البنك، تابع الجمعيات والديون والاشتراكات، واعرف سعر الدهب والدولار — كله في مكان واحد.

---

## Features

**Recording money**
- Full-screen keypad editor with a built-in calculator (`120+35×2`), categories, wallets, notes and dates.
- **Smart add** — type or *say* a sentence: `دفعت 150 أكل امبارح`, `قبضت المرتب 12 ألف`, `uber 85`.
- **Bank SMS parser** — paste a CIB / NBE / Vodafone Cash / InstaPay message and it becomes a transaction (amount, merchant, ATM → transfer, wallet hint).
- Transfers between wallets, undo on delete, search and filters, CSV export (opens in Excel with Arabic intact).

**Planning**
- **Wallets** — cash, bank, cards, e-wallets, with live balances including transfers.
- **Budgets** — monthly per category or *occasion* budgets with ready templates (Ramadan, Eid, school, summer), alerts at 80 % and 100 %.
- **Goals** — savings targets with "you need X per month".
- **Debts** — who owes you and whom you owe, partial payments.
- **Gameya (جمعية)** — rounds, your payout turn, paid/unpaid rounds.
- **Subscriptions & bills** — weekly / monthly / yearly, auto-recorded on the due date (no double charges, no back-charging), with a configurable reminder before each payment.

**Insights**
- Home dashboard with balance, monthly summary, smart insight cards (spending pace, top category, budget warnings, savings rate).
- Statistics: category donut, 6-month income/expense bars, daily spending line.
- Live **exchange rates** and **gold prices** (24K / 21K / 18K gram and gold pound) with a converter, cached for offline use.

**Experience**
- Arabic-first with full RTL, English available; Cairo typeface.
- Light / dark / system themes, teal + gold brand, new adaptive & themed launcher icon and native splash.
- Fingerprint / Face ID app lock, "hide amounts" privacy mode.
- Bill reminders and an optional daily 9 PM "did you log today?" reminder.
- Works offline (Firestore persistence); syncs when back online.
- Legacy v1 data (free-text categories, old subscriptions) is migrated automatically on read.

---

## Architecture

```
lib/
├── core/        theme, colors, icons, l10n strings, formatters, date & parse utils
├── data/        models, default categories, repositories (auth, Firestore, rates)
├── domain/      pure Dart logic: analytics, insights, smart & SMS parsers,
│                subscription scheduler, calculator  (fully unit-tested)
├── logic/       Cubits: settings, finance, rates
├── services/    notifications, biometrics, CSV export
└── ui/          screens & widgets (shell, home, transactions, stats, planning, …)
```

- **State**: `flutter_bloc` Cubits. `FinanceCubit` merges live Firestore streams into one immutable `FinanceState`.
- **Data**: `users/{uid}/{transactions, wallets, categories, budgets, goals, debts, gameyas, subscriptions}`. Writes are fire-and-forget so the app never hangs offline; write errors are surfaced as toasts.
- **Subscriptions** are charged with deterministic document ids (`sub_{id}_{yyyymmdd}`), so charging twice from two devices is idempotent.
- **Rates**: [exchangerate-api.com](https://www.exchangerate-api.com) (USD base) and [gold-api.com](https://gold-api.com) (XAU spot), no API keys needed.

---

## Getting started

### Requirements
- Flutter **3.38+** (Dart 3.10+). Tested with Flutter 3.50.
- **JDK 17 or 21** for Android builds (Gradle 9.5 / AGP 9.3 do not run on JDK 25 yet):
  ```bash
  flutter config --jdk-dir="<path to jdk-21>"
  ```
- On Windows, enable **Developer Mode** (plugins need symlink support).

### Run
```bash
git clone <your-fork-url>
cd personal_expense_tracker
flutter pub get
flutter run
```

### Firebase
The app expects a Firebase project with **Email/Password Auth** and **Cloud Firestore**.
`lib/firebase_options.dart` and `android/app/google-services.json` point to the current project; to use your own run `flutterfire configure`, then deploy the rules:

```bash
firebase deploy --only firestore:rules
```

### Tests
```bash
flutter analyze
flutter test            # 69 unit & widget tests
```

End-to-end tests (`integration_test/`) drive the real app on a device or
emulator — sign up, add an expense, rename, change password and email, delete
the account — against the **Firebase Local Emulator Suite**, never production:

```powershell
powershell -File tool/integration_test.ps1 [-Device emulator-5554]
```

The app connects to the emulators only when built with
`--dart-define=USE_FIREBASE_EMULATOR=true`; the test refuses to run without it.
Debug builds allow plain HTTP to `127.0.0.1` / `localhost` / `10.0.2.2` only
(`android/app/src/debug/res/xml/network_security_config.xml`) so they can reach
the emulators; release builds allow no cleartext traffic.

On an Android Studio emulator, start it **with a window** (`-gpu host`): the
headless build (`-no-window`) crashed intermittently on this machine.

### Release builds & signing
- Package / bundle id: **`com.masroofy.app`**.
- Release builds are signed with an upload key read from
  `android/key.properties` (git-ignored):
  ```properties
  storePassword=...
  keyPassword=...
  keyAlias=upload
  storeFile=C:/path/to/masroofy-upload.jks
  ```
  Without that file (CI, a fresh clone) release builds fall back to the debug
  key. **Back up the keystore and its password** — Play App Signing can reset
  a lost upload key, but only through Play support.
- Release builds are shrunk with R8 (`android/app/proguard-rules.pro`).
- Crash reporting: **Firebase Crashlytics**, enabled in release builds only.
  Uncaught Flutter/async errors are fatal reports; handled-but-unexpected
  errors go through `ErrorReporter.report`.

```bash
flutter build appbundle          # for Google Play
flutter build apk --release      # for side-loading
```

### CI
GitHub Actions runs analyze + unit tests and an Android release build on
every PR. The iOS build (`flutter build ios --no-codesign`, macOS runner) runs
after merging to `main` or on demand.

### Regenerating icons & splash
The icon is drawn in code — edit `tool/generate_icon.py` and run:
```bash
python tool/generate_icon.py
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

---

## Roadmap
- Receipt scanning (OCR) and an AI money assistant (needs a backend for API keys).
- Google Sign-In (needs SHA-1 fingerprints in the Firebase console).
- Home-screen widget and automatic SMS reading (Android permission review).

## Credits & License
- Code: MIT.
- [Cairo](https://fonts.google.com/specimen/Cairo) font by Mohamed Gaber — SIL Open Font License 1.1.
