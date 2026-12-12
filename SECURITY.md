# Security policy

## Reporting a vulnerability

Please **do not open a public issue** for security problems.

Report them privately through
[GitHub security advisories](https://github.com/mohamed-riash/personal_expense_tracker/security/advisories/new).
Include the steps to reproduce and the app version. You should get a reply
within a few days.

## Scope

- The Android / iOS app in this repository.
- The Firestore security rules in `firestore.rules`.

## Notes

- The Firebase configuration in `lib/firebase_options.dart` and
  `android/app/google-services.json` is public by design: it identifies the
  project but grants no access. Data is protected by Firebase Authentication
  and the Firestore rules, which only let a signed-in user read and write
  their own `users/{uid}` tree.
- Release signing keys are never committed.
