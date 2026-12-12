import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/digits.dart';
import '../data/providers.dart';

enum Role { owner, staff, tenant }

class Settings {
  const Settings({
    this.locale = const Locale('bn'), // Bangla is the default.
    this.digitsChoice,
    this.theme = ThemeMode.system,
    this.role = Role.owner,
    this.offline = false,
  });

  final Locale locale;

  /// Null until the user picks; then it wins over the language default.
  final DigitStyle? digitsChoice;

  /// Bangla text gets Bangla digits, so amounts match the dates.
  DigitStyle get digits =>
      digitsChoice ??
      (locale.languageCode == 'bn' ? DigitStyle.bangla : DigitStyle.latin);
  final ThemeMode theme;
  final Role role;

  /// Demo switch that simulates having no network.
  final bool offline;

  Settings copyWith({
    Locale? locale,
    DigitStyle? digitsChoice,
    ThemeMode? theme,
    Role? role,
    bool? offline,
  }) =>
      Settings(
        locale: locale ?? this.locale,
        digitsChoice: digitsChoice ?? this.digitsChoice,
        theme: theme ?? this.theme,
        role: role ?? this.role,
        offline: offline ?? this.offline,
      );
}

class SettingsNotifier extends Notifier<Settings> {
  @override
  Settings build() => const Settings();

  void setLanguage(String code) =>
      state = state.copyWith(locale: Locale(code));
  void setBanglaDigits(bool on) => state =
      state.copyWith(
          digitsChoice: on ? DigitStyle.bangla : DigitStyle.latin);
  void setTheme(ThemeMode mode) => state = state.copyWith(theme: mode);
  void setRole(Role role) => state = state.copyWith(role: role);

  void setOffline(bool offline) {
    ref.read(demoStoreProvider).setOffline(offline);
    state = state.copyWith(offline: offline);
  }
}

final settingsProvider =
    NotifierProvider<SettingsNotifier, Settings>(SettingsNotifier.new);
