# Changelog

## 2.1.0 — Release readiness

### New
- Account settings: edit name, change password or email, verify email, reset by email, delete account with all data.
- Firebase Crashlytics (release builds only) with handled-error reporting.
- End-to-end integration tests against the Firebase Local Emulator Suite.
- CI builds the Android release and the iOS app (no signing).
- Download page at https://expense-tracker-app-7140e.web.app, with the APK on GitHub Releases (`tool/release.ps1`).

### Changed
- Package / bundle id is now `com.masroofy.app` (new Firebase Android & iOS apps). Install it fresh; it does not replace the old `com.example…` build.
- Release builds are signed with a dedicated upload key and shrunk with R8.
- iOS minimum version 15.0 (required by Firebase).
- The APK holds 64-bit (arm64) code only, so 32-bit phones refuse it instead of crashing on launch.
- The source is now proprietary (all rights reserved); see LICENSE.

### Fixed
- Settings showed version 2.0.0.

## 2.0.0 — Masroofy

A ground-up rewrite of the app.

### New
- New brand: **مصروفي / Masroofy**, teal + gold palette, Cairo typeface, new adaptive/themed launcher icon and native splash.
- Arabic-first UI with full RTL and an English option; light / dark / system themes.
- Onboarding, password reset, biometric app lock, hide-amounts mode.
- Keypad transaction editor with calculator, transfers between wallets, undo delete.
- Smart add from a sentence or voice; bank / wallet SMS parser.
- Wallets, categories (default + custom), monthly and occasion budgets with templates, savings goals, debts, gameya (جمعية).
- Insight cards, statistics (donut, 6-month bars, daily line), search, filters and CSV export.
- Live exchange rates and gold prices with a converter and offline cache.
- Bill reminders and an optional daily reminder.
- CI (analyze + tests) and 64 unit/widget tests.

### Fixed (from 1.x)
- Subscriptions no longer charge more than once per cycle, back-charge old cycles, or drift on short months.
- Navigation conflicts between the auth stream and manual routes.
- Offline writes no longer freeze the UI.

### Removed
- Unused SQLite layer, unused `google_fonts` / `flutter_svg` dependencies, a committed build log and an icon image from another app.

### Migration
- Existing Firestore data (free-text categories, old subscription documents) is read and migrated automatically.
