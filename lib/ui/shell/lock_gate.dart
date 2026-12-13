import 'package:masroofy/core/theme/app_colors.dart';
import 'package:masroofy/core/ui.dart';
import 'package:masroofy/services/biometric_service.dart';
import 'package:masroofy/ui/common/app_logo.dart';
import 'package:masroofy/ui/common/app_scope.dart';

/// Covers the app with a lock screen when biometric lock is on: at launch
/// and after the app spent more than [_relockAfter] in the background.
class LockGate extends StatefulWidget {
  const LockGate({super.key, required this.child});

  final Widget child;

  @override
  State<LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<LockGate> with WidgetsBindingObserver {
  static const _relockAfter = Duration(seconds: 30);

  bool _locked = false;
  bool _authenticating = false;
  DateTime? _backgroundedAt;
  bool _initialised = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialised) {
      _initialised = true;
      if (context.settings.biometricLock) {
        _locked = true;
        WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!context.settings.biometricLock) return;
    if (state == AppLifecycleState.paused) {
      // The system auth dialog itself pauses the app; ignore that.
      if (!_authenticating) _backgroundedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final at = _backgroundedAt;
      _backgroundedAt = null;
      if (at != null && DateTime.now().difference(at) > _relockAfter) {
        setState(() => _locked = true);
        _unlock();
      }
    }
  }

  Future<void> _unlock() async {
    if (_authenticating || !mounted) return;
    final s = context.s;
    final service = BiometricService.instance;
    if (!await service.isAvailable()) {
      // Never lock users out on devices without any screen lock.
      if (mounted) setState(() => _locked = false);
      return;
    }
    _authenticating = true;
    final ok = await service.authenticate(s.unlockReason);
    _authenticating = false;
    if (ok && mounted) setState(() => _locked = false);
  }

  @override
  Widget build(BuildContext context) {
    return _LockScope(
      locked: _locked,
      child: Stack(
        children: [
          widget.child,
          if (_locked)
            Positioned.fill(child: _LockScreen(onUnlock: _unlock)),
        ],
      ),
    );
  }
}

/// Lets widgets under [LockGate] wait for the unlock before showing dialogs,
/// which would otherwise open on top of the lock screen.
class _LockScope extends InheritedWidget {
  const _LockScope({required this.locked, required super.child});

  final bool locked;

  @override
  bool updateShouldNotify(_LockScope old) => locked != old.locked;
}

extension LockState on BuildContext {
  /// True while the lock screen covers the app. Rebuilds on change.
  bool get isAppLocked =>
      dependOnInheritedWidgetOfExactType<_LockScope>()?.locked ?? false;
}

class _LockScreen extends StatelessWidget {
  const _LockScreen({required this.onUnlock});

  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Material(
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: AppColors.heroGradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(),
              const AppLogo(size: 96),
              const SizedBox(height: 20),
              Text(
                s.appLocked,
                style:
                    context.text.headlineSmall?.copyWith(color: Colors.white),
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.all(24),
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.primary,
                  ),
                  onPressed: onUnlock,
                  icon: const Icon(Icons.fingerprint_rounded),
                  label: Text(s.unlock),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
