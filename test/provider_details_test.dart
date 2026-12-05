import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:janna_services/core/utils/launch_helpers.dart';
import 'package:janna_services/features/providers/provider_details_screen.dart';
import 'package:janna_services/features/providers/widgets/external_menu_button.dart';
import 'package:janna_services/shared/models/provider_details.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'helpers.dart';

Map<String, dynamic> detailsJson({
  Object? menuUrl = const _Missing(),
  List<Map<String, dynamic>> menu = const [],
  List<Map<String, dynamic>> gallery = const [],
}) =>
    {
      'id': 1,
      'name': "Sabiha's Oven",
      'slug': 'sabihas-oven',
      'description': 'Home-style baking',
      'phone': '01000000000',
      'whatsapp': '+201000000000',
      'location_url': 'https://maps.google.com/?q=x',
      if (menuUrl is! _Missing) 'menu_url': menuUrl,
      'area_type': 'inside_compound',
      'is_featured': false,
      'category': {'id': 2, 'name': 'Restaurants', 'slug': 'restaurants'},
      'gallery': gallery,
      'menu': menu,
      'products': const [],
      'banners': const [],
    };

class _Missing {
  const _Missing();
}

// Empty image_url: the media sliver renders nothing for it, so these tests do
// not depend on network images. Non-empty ones exercise the section header.
Map<String, dynamic> media(int id, String type, {String url = ''}) =>
    {'id': id, 'type': type, 'title': null, 'image_url': url, 'sort_order': id};

void main() {
  group('ProviderDetails.menuUrl parsing', () {
    test('valid https URL is kept (trimmed)', () {
      final d = ProviderDetails.fromJson(detailsJson(menuUrl: '  https://example.com/menu?a=1 '));
      expect(d.menuUrl, 'https://example.com/menu?a=1');
      expect(d.hasExternalMenu, isTrue);
    });

    test('null, empty, missing key and wrong types become null', () {
      for (final v in [null, '', '   ', 42, true, const <String>[]]) {
        expect(ProviderDetails.fromJson(detailsJson(menuUrl: v)).menuUrl, isNull, reason: '$v');
      }
      final old = ProviderDetails.fromJson(detailsJson()); // older backend: no key
      expect(old.menuUrl, isNull);
      expect(old.hasExternalMenu, isFalse);
    });

    test('unsafe or malformed URLs become null', () {
      for (final v in [
        'javascript:alert(1)',
        'data:text/html,hi',
        'file:///etc/passwd',
        'ftp://example.com/m',
        'example.com/menu',
        'https://',
        'https://user:pw@example.com',
        'http://[::1',
      ]) {
        expect(ProviderDetails.fromJson(detailsJson(menuUrl: v)).menuUrl, isNull, reason: v);
      }
    });

    test('menu images and external URL are independent', () {
      final d = ProviderDetails.fromJson(detailsJson(
        menuUrl: 'https://example.com/menu',
        menu: [media(1, 'menu', url: 'https://x/m.jpg')],
      ));
      expect(d.hasMenu, isTrue);
      expect(d.hasExternalMenu, isTrue);
    });
  });

  group('External menu button', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      LaunchHelpers.launcherOverride = null;
    });
    tearDown(() => LaunchHelpers.launcherOverride = null);

    Future<void> pumpDetails(WidgetTester tester, Map<String, dynamic> json, {String lang = 'en'}) async {
      await tester.binding.setSurfaceSize(const Size(400, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(testApp(
        Scaffold(body: ProviderDetailsBody(provider: ProviderDetails.fromJson(json))),
        lang: lang,
      ));
      await tester.pump();
    }

    final buttonFinder = find.byKey(const ValueKey('external-menu-button'));

    testWidgets('shown with English label when menu_url is set', (tester) async {
      await pumpDetails(tester, detailsJson(menuUrl: 'https://example.com/menu'));
      expect(buttonFinder, findsOneWidget);
      expect(find.text('View Online Menu'), findsOneWidget);
      expect(find.byIcon(Icons.menu_book_rounded), findsOneWidget);
      expect(find.byIcon(Icons.open_in_new_rounded), findsOneWidget);
      // Below the Call / WhatsApp / Location row.
      final callY = tester.getCenter(find.text('Call')).dy;
      expect(tester.getCenter(buttonFinder).dy, greaterThan(callY));
      // Full width (minus the 16px page padding on each side).
      expect(tester.getSize(buttonFinder).width, closeTo(400 - 32, 0.5));
    });

    testWidgets('Arabic label and RTL', (tester) async {
      await pumpDetails(tester, detailsJson(menuUrl: 'https://example.com/menu'), lang: 'ar');
      expect(find.text('عرض المنيو الإلكتروني'), findsOneWidget);
      expect(Directionality.of(tester.element(buttonFinder)), TextDirection.rtl);
      // In RTL the menu icon sits to the right of the external-link icon.
      expect(
        tester.getCenter(find.byIcon(Icons.menu_book_rounded)).dx,
        greaterThan(tester.getCenter(find.byIcon(Icons.open_in_new_rounded)).dx),
      );
    });

    testWidgets('hidden when menu_url is missing, null or unsafe', (tester) async {
      for (final json in [
        detailsJson(),
        detailsJson(menuUrl: null),
        detailsJson(menuUrl: ''),
        detailsJson(menuUrl: 'javascript:alert(1)'),
      ]) {
        await pumpDetails(tester, json);
        expect(buttonFinder, findsNothing);
        expect(find.text('View Online Menu'), findsNothing);
      }
    });

    testWidgets('menu image gallery stays visible with and without the button', (tester) async {
      // A: images only.
      await pumpDetails(tester, detailsJson(menu: [media(1, 'menu', url: 'https://x.test/m1.jpg')]));
      expect(find.text('Menu'), findsOneWidget);
      expect(buttonFinder, findsNothing);

      // C: images + link.
      await pumpDetails(tester, detailsJson(
        menuUrl: 'https://example.com/menu',
        menu: [media(1, 'menu', url: 'https://x.test/m1.jpg')],
        gallery: [media(2, 'gallery', url: 'https://x.test/g1.jpg')],
      ));
      expect(find.text('Menu'), findsOneWidget);
      expect(find.text('Gallery'), findsOneWidget);
      expect(buttonFinder, findsOneWidget);

      // B: link only — no empty menu section.
      await pumpDetails(tester, detailsJson(menuUrl: 'https://example.com/menu'));
      expect(find.text('Menu'), findsNothing);
      expect(buttonFinder, findsOneWidget);
    });

    testWidgets('tap opens the URL in an external app', (tester) async {
      final launched = <(Uri, LaunchMode)>[];
      LaunchHelpers.launcherOverride = (uri, mode) async {
        launched.add((uri, mode));
        return true;
      };
      await pumpDetails(tester, detailsJson(menuUrl: 'https://example.com/menu?x=1'));
      await tester.tap(buttonFinder);
      await tester.pump();
      expect(launched.single.$1.toString(), 'https://example.com/menu?x=1');
      expect(launched.single.$2, LaunchMode.externalApplication);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('shows a localized error when the URL cannot be opened', (tester) async {
      LaunchHelpers.launcherOverride = (uri, mode) async => throw Exception('no browser');
      await pumpDetails(tester, detailsJson(menuUrl: 'https://example.com/menu'), lang: 'ar');
      await tester.tap(buttonFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('تعذّر فتح المنيو الإلكتروني. حاول مرة أخرى لاحقاً.'), findsOneWidget);
    });

    testWidgets('standalone widget renders nothing for malformed URLs', (tester) async {
      await tester.pumpWidget(testApp(const Scaffold(body: ExternalMenuButton(url: 'not a url'))));
      expect(buttonFinder, findsNothing);
    });
  });
}
