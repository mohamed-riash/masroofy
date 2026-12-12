import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:personal_expense_tracker/core/theme/app_colors.dart';
import 'package:personal_expense_tracker/core/ui.dart';
import 'package:personal_expense_tracker/logic/settings/settings_cubit.dart';
import 'package:personal_expense_tracker/ui/common/app_logo.dart';
import 'package:personal_expense_tracker/ui/common/app_scope.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _finish() => context.read<SettingsCubit>().completeOnboarding();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final c = context.colors;
    final pages = [
      (
        icons: [Icons.receipt_long_rounded, Icons.mic_rounded, Icons.sms_rounded],
        title: s.onb1Title,
        body: s.onb1Body,
      ),
      (
        icons: [Icons.savings_rounded, Icons.flag_rounded, Icons.groups_rounded],
        title: s.onb2Title,
        body: s.onb2Body,
      ),
      (
        icons: [Icons.pie_chart_rounded, Icons.insights_rounded, Icons.auto_awesome_rounded],
        title: s.onb3Title,
        body: s.onb3Body,
      ),
    ];
    final last = _page == pages.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  const AppLogo(size: 40),
                  const SizedBox(width: 10),
                  Text(s.appName, style: context.text.titleLarge),
                  const Spacer(),
                  _LanguageToggle(),
                  if (!last)
                    TextButton(onPressed: _finish, child: Text(s.skip)),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: pages.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) {
                  final p = pages[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _Illustration(icons: p.icons),
                        const SizedBox(height: 40),
                        Text(
                          p.title,
                          textAlign: TextAlign.center,
                          style: context.text.headlineMedium,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          p.body,
                          textAlign: TextAlign.center,
                          style: context.text.bodyLarge?.copyWith(
                            color: c.onSurfaceVariant,
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < pages.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _page ? 26 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _page ? c.primary : c.outlineVariant,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
              child: FilledButton(
                onPressed: last
                    ? _finish
                    : () => _controller.nextPage(
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOutCubic,
                        ),
                child: Text(last ? s.getStarted : s.next),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Illustration extends StatelessWidget {
  const _Illustration({required this.icons});

  final List<IconData> icons;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 260,
      height: 240,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 220,
            height: 220,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [
                AppColors.primaryBright.withValues(alpha: 0.28),
                AppColors.primaryBright.withValues(alpha: 0.0),
              ]),
            ),
          ),
          Container(
            width: 132,
            height: 132,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(40),
              gradient: const LinearGradient(
                colors: AppColors.heroGradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.35),
                  blurRadius: 30,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Icon(icons[0], size: 64, color: Colors.white),
          ),
          PositionedDirectional(
            top: 18,
            end: 22,
            child: _Bubble(icon: icons[1], color: AppColors.gold),
          ),
          PositionedDirectional(
            bottom: 22,
            start: 18,
            child: _Bubble(icon: icons[2], color: const Color(0xFF6366F1)),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.6, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.elasticOut,
      builder: (context, v, child) => Transform.scale(scale: v, child: child),
      child: Container(
        width: 58,
        height: 58,
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Icon(icon, color: color, size: 30),
      ),
    );
  }
}

class _LanguageToggle extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final ar = context.isArabic;
    return TextButton.icon(
      onPressed: () =>
          context.read<SettingsCubit>().setLanguage(ar ? 'en' : 'ar'),
      icon: const Icon(Icons.translate_rounded, size: 18),
      label: Text(ar ? 'English' : 'العربية'),
    );
  }
}

/// Exposed for the auth screen.
class LanguageToggle extends StatelessWidget {
  const LanguageToggle({super.key});

  @override
  Widget build(BuildContext context) => _LanguageToggle();
}
