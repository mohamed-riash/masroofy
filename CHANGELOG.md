# Changelog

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
