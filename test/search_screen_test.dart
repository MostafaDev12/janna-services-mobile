import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:janna_services/features/search/search_screen.dart';
import 'package:janna_services/shared/models/paginated.dart';
import 'package:janna_services/shared/models/provider_summary.dart';
import 'package:janna_services/shared/widgets/provider_list_tile.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('loading (not "No results") while running, then a single compact row on phones',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final pending = Completer<Paginated<ProviderSummary>>();
    final keywords = <String>[];
    await tester.pumpWidget(testApp(
      SearchScreen(
        debounce: const Duration(milliseconds: 10),
        fetch: (kw, p) {
          keywords.add(kw);
          return pending.future;
        },
      ),
      lang: 'ar',
    ));

    // One character: hint only, no request.
    await tester.enterText(find.byKey(const ValueKey('search-field')), 'ص');
    await tester.pump(const Duration(milliseconds: 50));
    expect(keywords, isEmpty);
    expect(find.text('اكتب حرفين على الأقل للبحث.'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('search-field')), 'صيد');
    await tester.pump(const Duration(milliseconds: 50));
    expect(keywords, ['صيد']);
    expect(find.text('لا توجد نتائج'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsWidgets);

    pending.complete(page([summary(4, 'صيدلية سيف')]));
    await tester.pump();

    expect(find.byKey(const ValueKey('search-results-list')), findsOneWidget);
    expect(find.byType(ProviderListTile), findsOneWidget);
    expect(find.text('صيدلية سيف'), findsOneWidget);
    // The single row is sized to its content, not a tall half-width grid cell.
    final tile = tester.getSize(find.byType(ProviderListTile));
    expect(tile.width, greaterThan(350));
    expect(tile.height, lessThan(160));
  });

  testWidgets('empty state after the request completes; retry after an error', (tester) async {
    var calls = 0;
    await tester.pumpWidget(testApp(
      SearchScreen(
        debounce: Duration.zero,
        fetch: (kw, p) async {
          calls++;
          if (calls == 1) throw Exception('offline');
          return page([]);
        },
      ),
    ));

    await tester.enterText(find.byKey(const ValueKey('search-field')), 'xyz');
    await tester.pump();
    await tester.pump();
    expect(find.text('Retry'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump();
    expect(calls, 2);
    expect(find.text('No results found'), findsOneWidget);
  });

  testWidgets('tablets keep the card grid', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(testApp(
      SearchScreen(debounce: Duration.zero, fetch: (kw, p) async => page([summary(1, 'Seif Pharmacy')])),
    ));
    await tester.enterText(find.byKey(const ValueKey('search-field')), 'seif');
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('search-results-grid')), findsOneWidget);
  });
}
