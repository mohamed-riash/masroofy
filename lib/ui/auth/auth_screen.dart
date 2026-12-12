import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:personal_expense_tracker/core/theme/app_colors.dart';
import 'package:personal_expense_tracker/core/ui.dart';
import 'package:personal_expense_tracker/data/repositories/auth_repository.dart';
import 'package:personal_expense_tracker/ui/auth/onboarding_screen.dart';
import 'package:personal_expense_tracker/ui/common/app_logo.dart';
import 'package:personal_expense_tracker/ui/common/app_scope.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _signUp = false;
  bool _loading = false;
  bool _obscure = true;

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String _message(AuthFailure f) {
    final s = context.s;
    return switch (f) {
      AuthFailure.invalidEmail => s.invalidEmail,
      AuthFailure.weakPassword => s.weakPassword,
      AuthFailure.emailInUse => s.emailInUse,
      AuthFailure.wrongCredentials => s.wrongCredentials,
      AuthFailure.tooManyRequests => s.tooManyRequests,
      AuthFailure.network => s.noInternet,
      AuthFailure.unknown => s.somethingWrong,
    };
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final repo = context.read<AuthRepository>();
    try {
      if (_signUp) {
        await repo.signUp(_name.text, _email.text, _password.text);
      } else {
        await repo.signIn(_email.text, _password.text);
      }
      // The auth gate swaps to the app on success.
    } on AuthException catch (e) {
      if (mounted) context.toast(_message(e.failure), error: true);
    } catch (_) {
      if (mounted) context.toast(context.s.somethingWrong, error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _forgot() async {
    final s = context.s;
    if (!_emailRegex.hasMatch(_email.text.trim())) {
      context.toast(s.enterEmailFirst, error: true);
      return;
    }
    try {
      await context.read<AuthRepository>().sendPasswordReset(_email.text);
      if (mounted) context.toast(s.resetSent);
    } on AuthException catch (e) {
      if (mounted) context.toast(_message(e.failure), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final c = context.colors;
    return Scaffold(
      body: Stack(
        children: [
          Container(
            height: 300,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: AppColors.heroGradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(40)),
            ),
          ),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Theme(
                    data: Theme.of(context).copyWith(
                      textButtonTheme: TextButtonThemeData(
                        style: TextButton.styleFrom(foregroundColor: Colors.white),
                      ),
                    ),
                    child: const LanguageToggle(),
                  ),
                ),
                const SizedBox(height: 8),
                const Center(child: AppLogo(size: 84)),
                const SizedBox(height: 14),
                Text(
                  s.appName,
                  textAlign: TextAlign.center,
                  style: context.text.headlineMedium
                      ?.copyWith(color: Colors.white),
                ),
                Text(
                  s.tagline,
                  textAlign: TextAlign.center,
                  style: context.text.bodyLarge
                      ?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
                ),
                const SizedBox(height: 28),
                Card(
                  elevation: 6,
                  shadowColor: Colors.black26,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: _formKey,
                      child: AnimatedSize(
                        duration: const Duration(milliseconds: 250),
                        alignment: Alignment.topCenter,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              _signUp ? s.createAccount : s.welcomeBack,
                              style: context.text.titleLarge,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _signUp ? s.signupSubtitle : s.loginSubtitle,
                              style: context.text.bodyMedium
                                  ?.copyWith(color: c.onSurfaceVariant),
                            ),
                            const SizedBox(height: 20),
                            if (_signUp) ...[
                              TextFormField(
                                controller: _name,
                                textInputAction: TextInputAction.next,
                                textCapitalization: TextCapitalization.words,
                                decoration: InputDecoration(
                                  labelText: s.displayName,
                                  prefixIcon:
                                      const Icon(Icons.person_outline_rounded),
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                            TextFormField(
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                              textDirection: TextDirection.ltr,
                              decoration: InputDecoration(
                                labelText: s.email,
                                prefixIcon: const Icon(Icons.mail_outline_rounded),
                              ),
                              validator: (v) =>
                                  _emailRegex.hasMatch((v ?? '').trim())
                                      ? null
                                      : s.invalidEmail,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _password,
                              obscureText: _obscure,
                              textInputAction: _signUp
                                  ? TextInputAction.next
                                  : TextInputAction.done,
                              autofillHints: [
                                _signUp
                                    ? AutofillHints.newPassword
                                    : AutofillHints.password,
                              ],
                              textDirection: TextDirection.ltr,
                              onFieldSubmitted: (_) {
                                if (!_signUp) _submit();
                              },
                              decoration: InputDecoration(
                                labelText: s.password,
                                prefixIcon: const Icon(Icons.lock_outline_rounded),
                                suffixIcon: IconButton(
                                  onPressed: () =>
                                      setState(() => _obscure = !_obscure),
                                  icon: Icon(_obscure
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined),
                                ),
                              ),
                              validator: (v) =>
                                  (v ?? '').length < 6 ? s.weakPassword : null,
                            ),
                            if (_signUp) ...[
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _confirm,
                                obscureText: _obscure,
                                textDirection: TextDirection.ltr,
                                onFieldSubmitted: (_) => _submit(),
                                decoration: InputDecoration(
                                  labelText: s.confirmPassword,
                                  prefixIcon:
                                      const Icon(Icons.lock_reset_rounded),
                                ),
                                validator: (v) => v != _password.text
                                    ? s.passwordsDontMatch
                                    : null,
                              ),
                            ],
                            if (!_signUp)
                              Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: TextButton(
                                  onPressed: _loading ? null : _forgot,
                                  child: Text(s.forgotPassword),
                                ),
                              )
                            else
                              const SizedBox(height: 20),
                            FilledButton(
                              onPressed: _loading ? null : _submit,
                              child: _loading
                                  ? const SizedBox.square(
                                      dimension: 22,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2.5),
                                    )
                                  : Text(_signUp ? s.signup : s.login),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(_signUp ? s.haveAccount : s.noAccount),
                    TextButton(
                      onPressed: _loading
                          ? null
                          : () => setState(() {
                                _signUp = !_signUp;
                                _formKey.currentState?.reset();
                              }),
                      child: Text(_signUp ? s.login : s.signup),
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
