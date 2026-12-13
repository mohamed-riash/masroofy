# Changelog

## 2.2.0 — Update notices

### New
- Update notices: the app checks the download page for a newer version when
  it opens, and shows what's new with a button to the download page. "Later"
  hides that version for 3 days. Settings → About → Check for updates checks
  on demand.
- On Android a background check every ~12 hours sends a notification when a
  new version is out, even if the app is closed. Tapping it opens the
  download page.
- `tool/release.ps1` publishes `version.json` next to the download page.
  `-Required` makes the release mandatory: older builds show a dialog that
  cannot be dismissed until they update.

### Changed
- Payment reminders now cover the next 3 cycles of each subscription and
  gameya (up to 120 days ahead), so they keep coming even if the app is not
  opened for a while.
- Rescheduling reminders no longer clears notifications already on screen.
- The Developer section in Settings keeps only the portfolio link.

## 2.1.2 — Meet the developer

### New
- A Developer section at the bottom of Settings with links to the
  developer's portfolio, GitHub, LinkedIn, Facebook, Instagram and TikTok,
  and an email shortcut. Links open in the browser or the matching app.

### Changed
- The line under the logo in Settings now reads "By M.Riash".

## 2.1.1 — Safer amounts

### Fixed
- Typing very large numbers could crash the app: the keypad let a result
  grow to Infinity, which broke formatting and charts. Amounts are now
  limited to 999,999,999 everywhere (keypad, amount fields, converter,
  smart add, bank SMS), and the app explains the limit instead of ignoring
  the key.
- Long calculator expressions shrink to fit instead of overflowing.
- Numbers that Firestore stored as Infinity / NaN are read as 0 instead of
  crashing the screens that show them.

### Changed
- Everything is now named Masroofy: the Dart package, the desktop and web
  builds, and the download page at https://masroofyapp.web.app (the old
  address redirects there).

## 2.1.0 — Release readiness

### New
- Account settings: edit name, change password or email, verify email, reset by email, delete account with all data.
- Firebase Crashlytics (release builds only) with handled-error reporting.
- End-to-end integration tests against the Firebase Local Emulator Suite.
- CI builds the Android release and the iOS app (no signing).
- Download page at https://masroofyapp.web.app, with the APK on GitHub Releases (`tool/release.ps1`).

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
