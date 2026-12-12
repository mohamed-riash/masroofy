<div align="center">

<img src="assets/icon/app_icon.png" alt="Masroofy icon" width="112" height="112">

# مصروفي · Masroofy

**A bilingual (Arabic / English) personal finance app for Egypt and the Arab world.**

Track cash, cards and e-wallets, جمعيات and debts, budgets and savings goals,
and see where your money actually goes.

[![CI](https://github.com/mohamed-riash/personal_expense_tracker/actions/workflows/ci.yml/badge.svg)](https://github.com/mohamed-riash/personal_expense_tracker/actions/workflows/ci.yml)
[![Latest release](https://img.shields.io/github/v/release/mohamed-riash/personal_expense_tracker?label=release&color=0F766E)](https://github.com/mohamed-riash/personal_expense_tracker/releases/latest)
![Platform](https://img.shields.io/badge/platform-Android%20%7C%20iOS-0F766E)
![Flutter](https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter)
[![License](https://img.shields.io/badge/license-proprietary-lightgrey)](LICENSE)

**[⬇ Download for Android](https://expense-tracker-app-7140e.web.app)**

</div>

> تطبيق مصاريف ذكي بالعربي والإنجليزي: سجّل بصوتك أو بجملة، الصق رسالة البنك،
> تابع الجمعيات والديون والاشتراكات، واعرف سعر الدهب والدولار، كله في مكان واحد.

---

## Features

**Recording money**
- Full-screen keypad with a built-in calculator (`120+35×2`), categories, wallets, notes and dates.
- **Smart add**: type or *say* a sentence such as `دفعت 150 أكل امبارح`, `قبضت المرتب 12 ألف` or `uber 85`.
- **Bank SMS parser**: paste a CIB, NBE, Vodafone Cash or InstaPay message and it becomes a transaction.
- Transfers between wallets, undo on delete, search and filters, CSV export that opens in Excel with Arabic intact.

**Planning**
- **Wallets**: cash, bank, cards and e-wallets with live balances.
- **Budgets**: monthly per category, or for occasions (Ramadan, Eid, school, summer), with alerts at 80 % and 100 %.
- **Savings goals** with "you need X per month".
- **Debts**: who owes you and whom you owe, with partial payments.
- **Gameya (جمعية)**: rounds, your payout turn, paid and unpaid rounds.
- **Subscriptions and bills**: recorded automatically on the due date, with a reminder before each payment.

**Insights**
- Home dashboard with balance, monthly summary and smart insight cards.
- Statistics: category donut, 6-month income and expense bars, daily spending line.
- Live **exchange rates** and **gold prices** (24K, 21K, 18K and the gold pound) with a converter, cached offline.

**Experience**
- Arabic first with full RTL, English available; Cairo typeface.
- Light, dark and system themes.
- Fingerprint / Face ID lock and a "hide amounts" privacy mode.
- Works offline and syncs when back online.

---

## Tech stack

| Area | Choice |
| --- | --- |
| UI | Flutter 3.50 (Dart 3.14), Material 3 |
| State | `flutter_bloc` Cubits |
| Backend | Firebase Authentication, Cloud Firestore |
| Crash reporting | Firebase Crashlytics (release builds only) |
| Rates | [exchangerate-api.com](https://www.exchangerate-api.com), [gold-api.com](https://gold-api.com) |
| CI | GitHub Actions: analyze, tests, Android and iOS builds |

### Architecture

```
lib/
├── core/        theme, colours, icons, strings (ar/en), formatters, utils
├── data/        models, default categories, repositories (auth, Firestore, rates)
├── domain/      pure Dart: analytics, insights, smart and SMS parsers,
│                subscription scheduler, calculator (fully unit-tested)
├── logic/       Cubits: settings, finance, rates
├── services/    notifications, biometrics, CSV export
└── ui/          screens and widgets
```

- `FinanceCubit` merges live Firestore streams into one immutable `FinanceState`.
- Data lives under `users/{uid}/{transactions, wallets, categories, budgets, goals, debts, gameyas, subscriptions}`.
  The [Firestore rules](firestore.rules) only let a signed-in user read and write their own tree.
- Writes are fire-and-forget so the app never hangs offline; failures surface as toasts and are reported to Crashlytics.
- Subscriptions are charged with deterministic document ids (`sub_{id}_{yyyymmdd}`), so two devices never charge twice.

---

## Development

### Requirements
- Flutter **3.38+** (tested with 3.50).
- **JDK 17 or 21** for Android builds: `flutter config --jdk-dir="<path to jdk-21>"`.
- On Windows, enable **Developer Mode** (plugins need symlinks).

### Run
```bash
flutter pub get
flutter run
```

### Tests
```bash
flutter analyze
flutter test
```

End-to-end tests in [`integration_test/`](integration_test) drive the real app on a device
or emulator (sign up, add an expense, rename, change password and email, delete the account)
against the **Firebase Local Emulator Suite**, never production:

```powershell
powershell -File tool/integration_test.ps1 [-Device emulator-5554]
```

The app talks to the emulators only when built with `--dart-define=USE_FIREBASE_EMULATOR=true`,
and the tests refuse to run without it. Debug builds allow plain HTTP to `127.0.0.1`, `localhost`
and `10.0.2.2` only, so they can reach the emulators; release builds allow no cleartext traffic.
On an Android Studio emulator, start it with a window (`-gpu host`): headless runs crashed
intermittently.

### Releases
- Package / bundle id: `com.masroofy.app`.
- Release builds are shrunk with R8 and signed with an upload key from `android/key.properties`
  (git-ignored; without it they fall back to the debug key).
- To publish a version, bump `version:` in [`pubspec.yaml`](pubspec.yaml) and `kAppVersion`,
  add a [changelog](CHANGELOG.md) entry, then run:
  ```powershell
  powershell -File tool/release.ps1
  ```
  It builds the signed APK, attaches it to a GitHub release `v<version>`, and updates the
  [download page](https://expense-tracker-app-7140e.web.app) (source in [`download/`](download)).

### Icons and splash
The icon is drawn in code: edit `tool/generate_icon.py`, then
```bash
python tool/generate_icon.py
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

---

## Roadmap
- Receipt scanning (OCR) and an AI money assistant.
- Google Sign-In.
- Home-screen widget and automatic bank SMS reading.

## Security
Please report vulnerabilities privately; see [SECURITY.md](SECURITY.md).

## License
Copyright © 2026 Mohamed Fayez. **All rights reserved.**

The source is public for viewing only; it may not be used, copied, modified or redistributed
without written permission. The app itself is free for personal use from the
[official releases](https://github.com/mohamed-riash/personal_expense_tracker/releases).
See [LICENSE](LICENSE).

The [Cairo](https://fonts.google.com/specimen/Cairo) typeface is licensed under the SIL Open Font License 1.1.
