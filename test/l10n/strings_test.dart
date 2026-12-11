import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:potion_lab/l10n/strings.dart';
import 'package:potion_lab/services/settings.dart';

Widget _localeHost(Locale locale, Widget child) {
  return MaterialApp(
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('en'), Locale('ar')],
    locale: locale,
    home: Scaffold(body: child),
  );
}

void main() {
  test('Eastern Arabic digits convert every digit', () {
    expect(Strings.toEasternDigits(0), '٠');
    expect(Strings.toEasternDigits(2026), '٢٠٢٦');
    expect(Strings.toEasternDigits(1000), '١٠٠٠');
  });

  test('language setting maps to a locale, and System follows the device', () {
    expect(Strings.localeFor(AppLanguage.system), isNull);
    expect(Strings.localeFor(AppLanguage.en), const Locale('en'));
    expect(Strings.localeFor(AppLanguage.ar), const Locale('ar'));
  });

  testWidgets('English strings are chosen under the en locale', (tester) async {
    late String text;
    await tester.pumpWidget(_localeHost(
      const Locale('en'),
      Builder(builder: (context) {
        text = Strings.of(context).t('playLevel', args: {'n': 42});
        return const SizedBox();
      }),
    ));
    expect(text, 'Play Level 42');
  });

  testWidgets('Arabic strings use Eastern digits under the ar locale', (tester) async {
    late String text;
    await tester.pumpWidget(_localeHost(
      const Locale('ar'),
      Builder(builder: (context) {
        text = Strings.of(context, eastern: true).t('playLevel', args: {'n': 42});
        return const SizedBox();
      }),
    ));
    expect(text, 'العب المرحلة ٤٢');
  });

  testWidgets('Arabic screens use right-to-left direction', (tester) async {
    late TextDirection dir;
    await tester.pumpWidget(_localeHost(
      const Locale('ar'),
      Builder(builder: (context) {
        dir = Directionality.of(context);
        return const SizedBox();
      }),
    ));
    expect(dir, TextDirection.rtl);
  });
}
