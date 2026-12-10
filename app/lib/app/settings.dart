import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/digits.dart';
import '../data/providers.dart';

enum Role { owner, staff, tenant }

class Settings {
  const Settings({
    this.locale = const Locale('bn'), // Bangla is the default.
    this.digits = DigitStyle.latin,
    this.theme = ThemeMode.system,
    this.role = Role.owner,
    this.offline = false,
  });

  final Locale locale;
  final DigitStyle digits;
  final ThemeMode theme;
  final Role role;

  /// Demo switch that simulates having no network.
  final bool offline;

  Settings copyWith({
    Locale? locale,
    DigitStyle? digits,
    ThemeMode? theme,
    Role? role,
    bool? offline,
  }) =>
      Settings(
        locale: locale ?? this.locale,
        digits: digits ?? this.digits,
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
      state.copyWith(digits: on ? DigitStyle.bangla : DigitStyle.latin);
  void setTheme(ThemeMode mode) => state = state.copyWith(theme: mode);
  void setRole(Role role) => state = state.copyWith(role: role);

  void setOffline(bool offline) {
    ref.read(demoStoreProvider).setOffline(offline);
    state = state.copyWith(offline: offline);
  }
}

final settingsProvider =
    NotifierProvider<SettingsNotifier, Settings>(SettingsNotifier.new);
