import 'package:personal_expense_tracker/core/l10n/strings.dart';
import 'package:personal_expense_tracker/core/ui.dart';
import 'package:personal_expense_tracker/core/utils/formatters.dart';
import 'package:personal_expense_tracker/logic/settings/settings_cubit.dart';

/// Exposes strings, formatter and settings to the widget tree.
///
/// Unlike `context.watch`, [AppScope.of] is safe to call from callbacks.
class AppScope extends InheritedWidget {
  AppScope({super.key, required this.settings, required super.child})
      : s = S(settings.isArabic),
        fmt = Formatter(
          s: S(settings.isArabic),
          currency: CurrencyInfo.byCode(settings.currencyCode),
          hideAmounts: settings.hideAmounts,
        );

  final SettingsState settings;
  final S s;
  final Formatter fmt;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => settings != oldWidget.settings;
}

extension AppContext on BuildContext {
  S get s => AppScope.of(this).s;
  Formatter get fmt => AppScope.of(this).fmt;
  SettingsState get settings => AppScope.of(this).settings;
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
  bool get isArabic => AppScope.of(this).s.isArabic;

  void toast(String message, {SnackBarAction? action, bool error = false}) {
    final messenger = ScaffoldMessenger.of(this);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text(message),
      action: action,
      backgroundColor: error ? colors.error : null,
      duration: Duration(seconds: action == null ? 2 : 4),
    ));
  }
}
