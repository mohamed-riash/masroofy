import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:masroofy/core/ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsState extends Equatable {
  const SettingsState({
    this.themeMode = ThemeMode.system,
    this.languageCode = 'ar',
    this.currencyCode = 'EGP',
    this.biometricLock = false,
    this.billReminders = true,
    this.dailyReminder = false,
    this.hideAmounts = false,
    this.onboardingDone = false,
  });

  final ThemeMode themeMode;
  final String languageCode;
  final String currencyCode;
  final bool biometricLock;
  final bool billReminders;
  final bool dailyReminder;
  final bool hideAmounts;
  final bool onboardingDone;

  bool get isArabic => languageCode == 'ar';
  Locale get locale => Locale(languageCode);

  SettingsState copyWith({
    ThemeMode? themeMode,
    String? languageCode,
    String? currencyCode,
    bool? biometricLock,
    bool? billReminders,
    bool? dailyReminder,
    bool? hideAmounts,
    bool? onboardingDone,
  }) =>
      SettingsState(
        themeMode: themeMode ?? this.themeMode,
        languageCode: languageCode ?? this.languageCode,
        currencyCode: currencyCode ?? this.currencyCode,
        biometricLock: biometricLock ?? this.biometricLock,
        billReminders: billReminders ?? this.billReminders,
        dailyReminder: dailyReminder ?? this.dailyReminder,
        hideAmounts: hideAmounts ?? this.hideAmounts,
        onboardingDone: onboardingDone ?? this.onboardingDone,
      );

  @override
  List<Object?> get props => [
        themeMode,
        languageCode,
        currencyCode,
        biometricLock,
        billReminders,
        dailyReminder,
        hideAmounts,
        onboardingDone,
      ];
}

/// App preferences, stored on the device.
class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit(this._prefs) : super(_read(_prefs));

  final SharedPreferences _prefs;

  static const _kTheme = 'theme_mode';
  /// Also read by the background update check, which has no cubit.
  static const languageKey = 'language';
  static const _kLang = languageKey;
  static const _kCurrency = 'currency';
  static const _kBiometric = 'biometric_lock';
  static const _kBills = 'bill_reminders';
  static const _kDaily = 'daily_reminder';
  static const _kHide = 'hide_amounts';
  static const _kOnboarding = 'onboarding_done';

  static SettingsState _read(SharedPreferences p) {
    final themeIndex = p.getInt(_kTheme) ?? ThemeMode.system.index;
    final lang = p.getString(_kLang);
    return SettingsState(
      themeMode: ThemeMode.values[themeIndex.clamp(0, ThemeMode.values.length - 1)],
      languageCode: (lang == 'en' || lang == 'ar') ? lang! : 'ar',
      currencyCode: p.getString(_kCurrency) ?? 'EGP',
      biometricLock: p.getBool(_kBiometric) ?? false,
      billReminders: p.getBool(_kBills) ?? true,
      dailyReminder: p.getBool(_kDaily) ?? false,
      hideAmounts: p.getBool(_kHide) ?? false,
      onboardingDone: p.getBool(_kOnboarding) ?? false,
    );
  }

  void setThemeMode(ThemeMode mode) {
    _prefs.setInt(_kTheme, mode.index);
    emit(state.copyWith(themeMode: mode));
  }

  void setLanguage(String code) {
    _prefs.setString(_kLang, code);
    emit(state.copyWith(languageCode: code));
  }

  void setCurrency(String code) {
    _prefs.setString(_kCurrency, code);
    emit(state.copyWith(currencyCode: code));
  }

  void setBiometricLock(bool value) {
    _prefs.setBool(_kBiometric, value);
    emit(state.copyWith(biometricLock: value));
  }

  void setBillReminders(bool value) {
    _prefs.setBool(_kBills, value);
    emit(state.copyWith(billReminders: value));
  }

  void setDailyReminder(bool value) {
    _prefs.setBool(_kDaily, value);
    emit(state.copyWith(dailyReminder: value));
  }

  void toggleHideAmounts() {
    final value = !state.hideAmounts;
    _prefs.setBool(_kHide, value);
    emit(state.copyWith(hideAmounts: value));
  }

  void completeOnboarding() {
    _prefs.setBool(_kOnboarding, true);
    emit(state.copyWith(onboardingDone: true));
  }
}
