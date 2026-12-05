import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:janna_services/core/i18n/locale_service.dart';
import 'package:janna_services/core/network/api_client.dart';
import 'package:janna_services/features/search/search_repository.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<Uri> requests;

  SearchRepository repo() {
    final client = MockClient((req) async {
      requests.add(req.url);
      return http.Response.bytes(
        utf8.encode(jsonEncode({
          'data': [
            {
              'id': 3,
              'name': 'صيدلية ١٩٠١١',
              'slug': '19011-pharmacy',
              'area_type': 'near_compound',
              'is_featured': true,
              'category': {'id': 3, 'name': 'الصيدليات', 'slug': 'pharmacies'},
            }
          ],
          'links': {},
          'meta': {'current_page': 1, 'last_page': 2, 'total': 16},
        })),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    return SearchRepository(ApiClient(httpClient: client, baseUrl: 'https://janna.af-devops.xyz/api/'));
  }

  setUp(() {
    requests = [];
    SharedPreferences.setMockInitialValues({});
  });

  test('Arabic keyword is UTF-8 percent-encoded and lang is sent', () async {
    await LocaleService.instance.setLocale(const Locale('ar'));
    final result = await repo().search('صيد');

    final uri = requests.single;
    expect(uri.scheme, 'https');
    expect(uri.host, 'janna.af-devops.xyz');
    expect(uri.path, '/api/search');
    expect(uri.queryParameters['keyword'], 'صيد');
    expect(uri.queryParameters['lang'], 'ar');
    expect(uri.queryParameters.containsKey('page'), isFalse);
    // Raw wire form: UTF-8 bytes of ص ي د, percent-encoded.
    expect(uri.query, contains('keyword=%D8%B5%D9%8A%D8%AF'));

    expect(result.items.single.name, 'صيدلية ١٩٠١١');
    expect(result.hasMore, isTrue);
  });

  test('English keyword with spaces and the English locale', () async {
    await LocaleService.instance.setLocale(const Locale('en'));
    await repo().search('seif pharmacy', page: 2);

    final uri = requests.single;
    expect(uri.queryParameters['keyword'], 'seif pharmacy');
    expect(uri.queryParameters['lang'], 'en');
    expect(uri.queryParameters['page'], '2');
  });

  test('Arabic-Indic and Persian digits survive encoding', () async {
    await repo().search('١٩٠١١');
    await repo().search('۱۹۰۱۱');
    await repo().search('19011');
    expect(requests.map((u) => u.queryParameters['keyword']), ['١٩٠١١', '۱۹۰۱۱', '19011']);
  });

  test('reserved characters are encoded, not interpreted', () async {
    await repo().search('a&b=c#d%');
    final uri = requests.single;
    expect(uri.queryParameters['keyword'], 'a&b=c#d%');
    expect(uri.queryParameters.keys.toSet(), {'lang', 'keyword'});
  });
}
