import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit/core/localization/locale_provider.dart';
import 'package:orbit/features/onboarding/screens/splash_language_screen.dart';
import 'package:orbit/main.dart';

void main() {
  testWidgets('OrbitApp renders startup splash and advances to language selection', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localeProvider.overrideWith(() => LocaleNotifier(AppLocales.english)),
        ],
        child: const OrbitApp(seenGuidelines: false),
      ),
    );

    expect(find.text('Orbit'), findsOneWidget);
    expect(find.text('Connect. Trade. Orbit.'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.byType(SplashLanguageScreen), findsOneWidget);
    expect(find.text('Choose Your Language'), findsOneWidget);
    expect(find.text('বাংলা'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
