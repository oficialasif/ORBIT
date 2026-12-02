import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppLocales {
  static const String prefKey = 'selected_locale';
  static const Locale english = Locale('en');
  static const Locale bangla = Locale('bn');

  static const List<Locale> supported = [english, bangla];

  static Locale fromCode(String? code) {
    if (code == bangla.languageCode) return bangla;
    return english;
  }
}

class LocaleNotifier extends Notifier<Locale> {
  final Locale initialLocale;

  LocaleNotifier([this.initialLocale = AppLocales.english]);

  @override
  Locale build() => initialLocale;

  Future<void> setLocale(Locale locale) async {
    if (AppLocales.supported.contains(locale)) {
      state = locale;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppLocales.prefKey, locale.languageCode);
    }
  }

  Future<void> toggleLocale() async {
    final next = state == AppLocales.english ? AppLocales.bangla : AppLocales.english;
    await setLocale(next);
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(LocaleNotifier.new);
