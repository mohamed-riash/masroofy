import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:personal_expense_tracker/core/l10n/strings.dart';
import 'package:personal_expense_tracker/core/theme/app_colors.dart';
import 'package:personal_expense_tracker/core/ui.dart';
import 'package:personal_expense_tracker/data/repositories/auth_repository.dart';
import 'package:personal_expense_tracker/logic/finance/finance_cubit.dart';
import 'package:personal_expense_tracker/logic/finance/finance_state.dart';
import 'package:personal_expense_tracker/services/notification_service.dart';
import 'package:personal_expense_tracker/ui/auth/auth_messages.dart';
import 'package:personal_expense_tracker/ui/common/app_scope.dart';
import 'package:personal_expense_tracker/ui/common/form_widgets.dart';
import 'package:personal_expense_tracker/ui/common/widgets.dart';

final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Initials for the avatar: first letter of up to two words of the name,
/// falling back to the email.
String initialsFor(String? name, String? email) {
  final words = (name ?? '')
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  if (words.isNotEmpty) {
    return words.take(2).map((w) => w.characters.first).join().toUpperCase();
  }
  final e = (email ?? '').trim();
  return e.isEmpty ? '؟' : e.characters.first.toUpperCase();
}

/// Text for any error coming out of an account operation.
String accountErrorText(S s, Object error) {
  if (error is AuthException) return authFailureMessage(s, error.failure);
  if (error is FirebaseException &&
      const {'unavailable', 'network-request-failed', 'deadline-exceeded'}
          .contains(error.code)) {
    return s.needsInternet;
  }
  return s.somethingWrong;
}

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final auth = context.read<AuthRepository>();

    return Scaffold(
      appBar: AppBar(title: Text(s.accountSettings)),
      body: StreamBuilder<User?>(
        stream: auth.userChanges(),
        initialData: auth.currentUser,
        builder: (context, snap) {
          final user = snap.data;
          if (user == null) return const SizedBox.shrink();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
            children: [
              _ProfileHeader(user: user),
              const SizedBox(height: 12),
              const _StatsRow(),
              if (!user.emailVerified) ...[
                const SizedBox(height: 12),
                const _VerifyEmailCard(),
              ],
              SectionHeader(s.profile),
              _Group(children: [
                _Tile(
                  icon: Icons.badge_rounded,
                  title: s.editName,
                  subtitle: user.displayName?.trim().isNotEmpty == true
                      ? user.displayName!.trim()
                      : null,
                  onTap: () => showSheet<void>(
                    context,
                    (_) => _NameSheet(initial: user.displayName ?? ''),
                  ),
                ),
              ]),
              SectionHeader(s.security),
              _Group(children: [
                _Tile(
                  icon: Icons.password_rounded,
                  title: s.changePassword,
                  onTap: () =>
                      showSheet<void>(context, (_) => const _PasswordSheet()),
                ),
                _Tile(
                  icon: Icons.alternate_email_rounded,
                  title: s.changeEmail,
                  subtitle: user.email,
                  onTap: () => showSheet<void>(
                    context,
                    (_) => _EmailSheet(currentEmail: user.email ?? ''),
                  ),
                ),
                _Tile(
                  icon: Icons.mark_email_unread_rounded,
                  title: s.resetByEmail,
                  subtitle: s.resetByEmailHint,
                  onTap: () async {
                    final email = user.email;
                    if (email == null) return;
                    try {
                      await auth.sendPasswordReset(email);
                      if (context.mounted) context.toast(s.resetSent);
                    } catch (e) {
                      if (context.mounted) {
                        context.toast(accountErrorText(s, e), error: true);
                      }
                    }
                  },
                ),
              ]),
              SectionHeader(s.dangerZone),
              _Group(children: [
                _Tile(
                  icon: Icons.delete_forever_rounded,
                  title: s.deleteAccount,
                  subtitle: s.deleteAccountHint,
                  danger: true,
                  onTap: () =>
                      showSheet<void>(context, (_) => const _DeleteSheet()),
                ),
              ]),
            ],
          );
        },
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Header & stats
// -----------------------------------------------------------------------------

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.user});

  final User user;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final name = user.displayName?.trim() ?? '';
    final created = user.metadata.creationTime;
    const onCard = Colors.white;

    return AppCard(
      padding: const EdgeInsets.all(20),
      gradient: const LinearGradient(
        begin: AlignmentDirectional.topStart,
        end: AlignmentDirectional.bottomEnd,
        colors: [AppColors.primaryDark, AppColors.primary],
      ),
      child: Row(
        children: [
          Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [AppColors.gold, AppColors.goldDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border.all(color: Colors.white24, width: 3),
            ),
            child: Text(
              initialsFor(name, user.email),
              style: context.text.headlineSmall?.copyWith(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty ? (user.email ?? '') : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.titleLarge?.copyWith(
                    color: onCard,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (name.isNotEmpty && user.email != null)
                  Text(
                    user.email!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textDirection: TextDirection.ltr,
                    style: context.text.bodyMedium
                        ?.copyWith(color: onCard.withValues(alpha: 0.8)),
                  ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _Chip(
                      icon: user.emailVerified
                          ? Icons.verified_rounded
                          : Icons.error_outline_rounded,
                      label: user.emailVerified
                          ? s.emailVerified
                          : s.emailNotVerified,
                      color: user.emailVerified
                          ? AppColors.primaryBright
                          : AppColors.gold,
                    ),
                    if (created != null)
                      _Chip(
                        icon: Icons.cake_rounded,
                        label: s.memberSince(context.fmt.fullDate(created)),
                        color: onCard,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.label, required this.color});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: context.text.labelMedium?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return BlocBuilder<FinanceCubit, FinanceState>(
      builder: (context, data) {
        final days = {
          for (final t in data.transactions)
            DateTime(t.date.year, t.date.month, t.date.day),
        }.length;
        final items = [
          (Icons.receipt_long_rounded, '${data.transactions.length}',
              s.statTransactions),
          (Icons.event_available_rounded, '$days', s.statDays),
          (Icons.account_balance_wallet_rounded, '${data.wallets.length}',
              s.statWallets),
        ];
        return Row(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(
                child: AppCard(
                  padding:
                      const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
                  child: Column(
                    children: [
                      Icon(items[i].$1, color: context.colors.primary),
                      const SizedBox(height: 6),
                      Text(items[i].$2,
                          style: context.text.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800)),
                      Text(
                        items[i].$3,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.labelMedium?.copyWith(
                            color: context.colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _VerifyEmailCard extends StatefulWidget {
  const _VerifyEmailCard();

  @override
  State<_VerifyEmailCard> createState() => _VerifyEmailCardState();
}

class _VerifyEmailCardState extends State<_VerifyEmailCard> {
  bool _busy = false;
  bool _sent = false;

  Future<void> _do(Future<void> Function() op, {String? success}) async {
    final s = context.s;
    setState(() => _busy = true);
    try {
      await op();
      if (mounted && success != null) context.toast(success);
    } catch (e) {
      if (mounted) context.toast(accountErrorText(s, e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final auth = context.read<AuthRepository>();
    final warn = context.colors.warning;

    return AppCard(
      color: warn.withValues(alpha: 0.12),
      border: Border.all(color: warn.withValues(alpha: 0.4)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.mark_email_unread_rounded, color: warn),
              const SizedBox(width: 10),
              Expanded(
                child: Text(s.verifyEmail,
                    style: context.text.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(_sent ? s.verificationSent : s.verifyEmailHint,
              style: context.text.bodyMedium),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonal(
                  onPressed: _busy
                      ? null
                      : () => _do(() async {
                            await auth.sendEmailVerification();
                            if (mounted) setState(() => _sent = true);
                          }),
                  child: Text(s.sendLink),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () => _do(() async {
                            await auth.reload();
                            if (!(auth.currentUser?.emailVerified ?? false) &&
                                mounted) {
                              this.context.toast(s.stillNotVerified);
                            }
                          }),
                  child: Text(s.refresh),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Sheets
// -----------------------------------------------------------------------------

/// Shared state for the account sheets: busy flag, inline error and the
/// submit wrapper. Errors are shown inside the sheet because a snackbar
/// would be hidden behind it.
mixin _SheetSubmit<T extends StatefulWidget> on State<T> {
  final formKey = GlobalKey<FormState>();
  bool busy = false;
  String? error;

  Future<void> submit(Future<void> Function() op, {String? success}) async {
    if (busy) return;
    FocusScope.of(context).unfocus();
    if (!(formKey.currentState?.validate() ?? true)) return;
    final s = context.s;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await op();
      if (!mounted) return;
      navigator.pop();
      if (success != null) {
        messenger.showSnackBar(SnackBar(content: Text(success)));
      }
    } catch (e) {
      if (mounted) setState(() => error = accountErrorText(s, e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  List<Widget> statusWidgets() => [
        if (busy)
          const Padding(
            padding: EdgeInsets.only(top: 14),
            child: LinearProgressIndicator(),
          ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Row(
              children: [
                Icon(Icons.error_outline_rounded,
                    color: context.colors.error, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(error!,
                      style: context.text.bodyMedium
                          ?.copyWith(color: context.colors.error)),
                ),
              ],
            ),
          ),
      ];
}

class _NameSheet extends StatefulWidget {
  const _NameSheet({required this.initial});

  final String initial;

  @override
  State<_NameSheet> createState() => _NameSheetState();
}

class _NameSheetState extends State<_NameSheet> with _SheetSubmit {
  late final _name = TextEditingController(text: widget.initial.trim());

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final s = context.s;
    final repo = context.read<AuthRepository>();
    submit(() => repo.updateDisplayName(_name.text), success: s.nameUpdated);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return SheetForm(
      title: s.editName,
      formKey: formKey,
      onSave: _save,
      children: [
        TextFormField(
          controller: _name,
          autofocus: true,
          maxLength: 40,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _save(),
          decoration: InputDecoration(
            labelText: s.displayName,
            prefixIcon: const Icon(Icons.person_outline_rounded),
          ),
          validator: (v) =>
              (v ?? '').trim().isEmpty ? s.nameRequired : null,
        ),
        ...statusWidgets(),
      ],
    );
  }
}

class _PasswordSheet extends StatefulWidget {
  const _PasswordSheet();

  @override
  State<_PasswordSheet> createState() => _PasswordSheetState();
}

class _PasswordSheetState extends State<_PasswordSheet> with _SheetSubmit {
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _save() {
    final s = context.s;
    final repo = context.read<AuthRepository>();
    submit(() => repo.changePassword(_current.text, _new.text),
        success: s.passwordChanged);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return SheetForm(
      title: s.changePassword,
      formKey: formKey,
      onSave: _save,
      children: [
        PasswordField(
          controller: _current,
          label: s.currentPassword,
          autofocus: true,
          autofill: AutofillHints.password,
          validator: (v) => (v ?? '').isEmpty ? s.wrongPassword : null,
        ),
        gap12,
        PasswordField(
          controller: _new,
          label: s.newPassword,
          autofill: AutofillHints.newPassword,
          validator: (v) {
            final value = v ?? '';
            if (value.length < 6) return s.weakPassword;
            if (value == _current.text) return s.samePassword;
            return null;
          },
        ),
        gap12,
        PasswordField(
          controller: _confirm,
          label: s.confirmNewPassword,
          autofill: AutofillHints.newPassword,
          action: TextInputAction.done,
          onSubmitted: _save,
          validator: (v) => v != _new.text ? s.passwordsDontMatch : null,
        ),
        ...statusWidgets(),
      ],
    );
  }
}

class _EmailSheet extends StatefulWidget {
  const _EmailSheet({required this.currentEmail});

  final String currentEmail;

  @override
  State<_EmailSheet> createState() => _EmailSheetState();
}

class _EmailSheetState extends State<_EmailSheet> with _SheetSubmit {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _save() {
    final s = context.s;
    final repo = context.read<AuthRepository>();
    final email = _email.text.trim();
    submit(() => repo.changeEmail(_password.text, email),
        success: s.emailChangeSent(email));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return SheetForm(
      title: s.changeEmail,
      formKey: formKey,
      onSave: _save,
      saveLabel: s.sendLink,
      children: [
        Text(s.changeEmailHint,
            style: context.text.bodyMedium
                ?.copyWith(color: context.colors.onSurfaceVariant)),
        gap12,
        TextFormField(
          controller: _email,
          autofocus: true,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          textDirection: TextDirection.ltr,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: s.newEmail,
            prefixIcon: const Icon(Icons.alternate_email_rounded),
          ),
          validator: (v) {
            final value = (v ?? '').trim();
            if (!_emailRegex.hasMatch(value)) return s.invalidEmail;
            if (value.toLowerCase() == widget.currentEmail.toLowerCase()) {
              return s.sameEmail;
            }
            return null;
          },
        ),
        gap12,
        PasswordField(
          controller: _password,
          label: s.currentPassword,
          autofill: AutofillHints.password,
          action: TextInputAction.done,
          onSubmitted: _save,
          validator: (v) => (v ?? '').isEmpty ? s.wrongPassword : null,
        ),
        ...statusWidgets(),
      ],
    );
  }
}

class _DeleteSheet extends StatefulWidget {
  const _DeleteSheet();

  @override
  State<_DeleteSheet> createState() => _DeleteSheetState();
}

class _DeleteSheetState extends State<_DeleteSheet> with _SheetSubmit {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _delete() {
    final auth = context.read<AuthRepository>();
    final finance = context.read<FinanceCubit>().repo;
    // On success the auth gate replaces the whole app with the sign-in
    // screen, so there is nothing left here to pop or toast.
    submit(() async {
      await auth.deleteAccount(_password.text, () async {
        await finance.deleteAllData();
        await NotificationService.instance.cancelAll();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final c = context.colors;
    return SheetForm(
      title: s.deleteAccount,
      formKey: formKey,
      onSave: _delete,
      saveLabel: busy ? s.deleting : s.deleteForever,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: c.error.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: c.error.withValues(alpha: 0.35)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.warning_amber_rounded, color: c.error),
              const SizedBox(width: 10),
              Expanded(
                child: Text(s.deleteAccountWarning,
                    style: context.text.bodyMedium?.copyWith(height: 1.5)),
              ),
            ],
          ),
        ),
        gap12,
        PasswordField(
          controller: _password,
          label: s.typePasswordToConfirm,
          autofill: AutofillHints.password,
          action: TextInputAction.done,
          onSubmitted: _delete,
          validator: (v) => (v ?? '').isEmpty ? s.wrongPassword : null,
        ),
        ...statusWidgets(),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Small pieces
// -----------------------------------------------------------------------------

/// Password input with a show/hide toggle.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.validator,
    this.autofocus = false,
    this.autofill,
    this.action = TextInputAction.next,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String>? validator;
  final bool autofocus;
  final String? autofill;
  final TextInputAction action;
  final VoidCallback? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      autofocus: widget.autofocus,
      obscureText: _obscure,
      textDirection: TextDirection.ltr,
      textInputAction: widget.action,
      autofillHints: widget.autofill == null ? null : [widget.autofill!],
      onFieldSubmitted: (_) => widget.onSubmitted?.call(),
      decoration: InputDecoration(
        labelText: widget.label,
        prefixIcon: const Icon(Icons.lock_outline_rounded),
        suffixIcon: IconButton(
          onPressed: () => setState(() => _obscure = !_obscure),
          icon: Icon(_obscure
              ? Icons.visibility_outlined
              : Icons.visibility_off_outlined),
        ),
      ),
      validator: widget.validator,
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
    required this.onTap,
    this.subtitle,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? context.colors.error : null;
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(title, style: TextStyle(color: color)),
      subtitle: subtitle == null
          ? null
          : Text(subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}
