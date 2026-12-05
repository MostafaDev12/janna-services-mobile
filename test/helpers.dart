import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:janna_services/core/theme/app_theme.dart';
import 'package:janna_services/shared/models/paginated.dart';
import 'package:janna_services/shared/models/provider_summary.dart';

/// MaterialApp configured like `main.dart` (locales, delegates, theme).
Widget testApp(Widget home, {String lang = 'en'}) {
  return MaterialApp(
    theme: AppTheme.light(),
    locale: Locale(lang),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: home,
  );
}

ProviderSummary summary(int id, String name) => ProviderSummary(
      id: id,
      name: name,
      slug: 'p-$id',
      areaType: 'inside_compound',
      isFeatured: false,
      categoryName: 'Pharmacies',
    );

Paginated<ProviderSummary> page(
  List<ProviderSummary> items, {
  int current = 1,
  int last = 1,
}) =>
    Paginated(items: items, currentPage: current, lastPage: last, total: items.length);
