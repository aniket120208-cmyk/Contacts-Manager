import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_providers.dart';

class ThemeModeController extends Notifier<ThemeMode> {
  static const String _storageKey = 'orbit_theme_mode';

  @override
  ThemeMode build() {
    final preferences = ref.watch(sharedPreferencesProvider);
    final stored = preferences.getString(_storageKey);
    return switch (stored) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  void toggle(Brightness currentBrightness) {
    final next = currentBrightness == Brightness.dark
        ? ThemeMode.light
        : ThemeMode.dark;
    setMode(next);
  }

  void setMode(ThemeMode mode) {
    state = mode;
    final preferences = ref.read(sharedPreferencesProvider);
    unawaited(preferences.setString(_storageKey, mode.name));
  }
}

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);
