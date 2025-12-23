import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Defines the supported locales
class AppLocales {
  static const Locale english = Locale('en');
  static const Locale bangla = Locale('bn');
  
  static const List<Locale> supported = [english, bangla];
}

class LocaleNotifier extends Notifier<Locale> {
  @override
  Locale build() {
    return AppLocales.english;
  }

  void setLocale(Locale locale) {
    if (AppLocales.supported.contains(locale)) {
      state = locale;
    }
  }

  void toggleLocale() {
    state = state == AppLocales.english ? AppLocales.bangla : AppLocales.english;
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(LocaleNotifier.new);
