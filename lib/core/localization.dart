import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppStrings {
  AppStrings(this.values);
  final Map<String, dynamic> values;
  String text(String key) => values[key] as String? ?? key;
  static AppStrings of(BuildContext context) =>
      Localizations.of<AppStrings>(context, AppStrings)!;
  static const delegate = _StringsDelegate();
}

class _StringsDelegate extends LocalizationsDelegate<AppStrings> {
  const _StringsDelegate();
  @override
  bool isSupported(Locale locale) => ['en', 'km'].contains(locale.languageCode);
  @override
  Future<AppStrings> load(Locale locale) async => AppStrings(
    jsonDecode(
          await rootBundle.loadString(
            'lib/l10n/app_${locale.languageCode}.arb',
          ),
        )
        as Map<String, dynamic>,
  );
  @override
  bool shouldReload(_StringsDelegate old) => false;
}

extension Translate on BuildContext {
  String t(String key) => AppStrings.of(this).text(key);
}
