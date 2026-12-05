import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:janna_services/features/search/provider_search_controller.dart';
import 'package:janna_services/shared/models/paginated.dart';
import 'package:janna_services/shared/models/provider_summary.dart';

import 'helpers.dart';

/// Records each request and lets the test decide when (and how) it completes.
class FakeBackend {
  final calls = <({String keyword, int page, Completer<Paginated<ProviderSummary>> c})>[];

  Future<Paginated<ProviderSummary>> fetch(String keyword, int page) {
    final c = Completer<Paginated<ProviderSummary>>();
    calls.add((keyword: keyword, page: page, c: c));
    return c.future;
  }
}

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 1));

void main() {
  late FakeBackend backend;
  late ProviderSearchController ctrl;

  setUp(() {
    backend = FakeBackend();
    ctrl = ProviderSearchController(fetch: backend.fetch, debounce: Duration.zero);
  });

  tearDown(() => ctrl.dispose());

  test('does not search before two characters', () async {
    ctrl.onQueryChanged('ص');
    await settle();
    expect(backend.calls, isEmpty);
    expect(ctrl.status, SearchStatus.tooShort);

    ctrl.onQueryChanged('');
    expect(ctrl.status, SearchStatus.idle);

    ctrl.onQueryChanged('صي');
    await settle();
    expect(backend.calls.single.keyword, 'صي');
  });

  test('debounce collapses fast typing into one request', () async {
    final slow = ProviderSearchController(
      fetch: backend.fetch,
      debounce: const Duration(milliseconds: 30),
    );
    addTearDown(slow.dispose);

    for (final t in ['صي', 'صيد', 'صيدل', 'صيدلي']) {
      slow.onQueryChanged(t);
    }
    expect(slow.status, SearchStatus.loading);
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(backend.calls.map((c) => c.keyword), ['صيدلي']);
  });

  test('never reports "empty" while the request is running', () async {
    ctrl.onQueryChanged('xyz');
    expect(ctrl.status, SearchStatus.loading); // debounce pending
    await settle();
    expect(ctrl.status, SearchStatus.loading); // request in flight

    backend.calls.single.c.complete(page([]));
    await settle();
    expect(ctrl.status, SearchStatus.empty);
    expect(ctrl.keyword, 'xyz');
  });

  test('an older response arriving last does not replace newer results', () async {
    ctrl.onQueryChanged('صي');
    await settle();
    ctrl.onQueryChanged('صيد');
    await settle();
    expect(backend.calls.map((c) => c.keyword), ['صي', 'صيد']);

    // Newer first, then the stale one.
    backend.calls[1].c.complete(page([summary(1, 'صيدلية سيف')]));
    await settle();
    backend.calls[0].c.complete(page([summary(9, 'stale')]));
    await settle();

    expect(ctrl.results.map((p) => p.id), [1]);
    expect(ctrl.keyword, 'صيد');
  });

  test('an older response arriving first is ignored, newer still applies', () async {
    ctrl.onQueryChanged('ph');
    await settle();
    ctrl.onQueryChanged('pharmacy');
    await settle();

    backend.calls[0].c.complete(page([summary(9, 'stale')]));
    await settle();
    expect(ctrl.results, isEmpty);
    expect(ctrl.status, SearchStatus.loading);

    backend.calls[1].c.complete(page([summary(2, 'Seif Pharmacy')]));
    await settle();
    expect(ctrl.results.map((p) => p.id), [2]);
  });

  test('a stale error does not override newer results', () async {
    ctrl.onQueryChanged('ab');
    await settle();
    ctrl.onQueryChanged('abc');
    await settle();
    backend.calls[1].c.complete(page([summary(1, 'abc')]));
    await settle();
    backend.calls[0].c.completeError(Exception('timeout'));
    await settle();
    expect(ctrl.status, SearchStatus.results);
    expect(ctrl.error, isNull);
  });

  test('clearing the field cancels an in-flight request', () async {
    ctrl.onQueryChanged('صيد');
    await settle();
    ctrl.onQueryChanged('');
    backend.calls.single.c.complete(page([summary(1, 'late')]));
    await settle();
    expect(ctrl.status, SearchStatus.idle);
    expect(ctrl.results, isEmpty);
  });

  test('error, then retry with the same keyword sends a new request', () async {
    ctrl.onQueryChanged('صيد');
    await settle();
    backend.calls.single.c.completeError(Exception('offline'));
    await settle();
    expect(ctrl.status, SearchStatus.error);

    ctrl.retry();
    expect(ctrl.status, SearchStatus.loading);
    expect(backend.calls, hasLength(2));
    expect(backend.calls[1].keyword, 'صيد');

    backend.calls[1].c.complete(page([summary(1, 'ok')]));
    await settle();
    expect(ctrl.status, SearchStatus.results);
  });

  test('submit skips the debounce', () async {
    final slow = ProviderSearchController(
      fetch: backend.fetch,
      debounce: const Duration(seconds: 5),
    );
    addTearDown(slow.dispose);
    slow.onQueryChanged('19011');
    slow.submit('19011');
    expect(backend.calls.single.keyword, '19011');
  });

  test('loadMore appends the next page without duplicates', () async {
    ctrl.onQueryChanged('صيد');
    await settle();
    backend.calls[0].c.complete(page([summary(1, 'a'), summary(2, 'b')], current: 1, last: 2));
    await settle();
    expect(ctrl.hasMore, isTrue);

    final more = ctrl.loadMore();
    expect(backend.calls[1].page, 2);
    backend.calls[1].c.complete(page([summary(2, 'b'), summary(3, 'c')], current: 2, last: 2));
    await more;
    expect(ctrl.results.map((p) => p.id), [1, 2, 3]);
    expect(ctrl.hasMore, isFalse);
  });

  test('a page for an old keyword is dropped after the keyword changes', () async {
    ctrl.onQueryChanged('صيد');
    await settle();
    backend.calls[0].c.complete(page([summary(1, 'a')], current: 1, last: 3));
    await settle();

    final more = ctrl.loadMore();
    ctrl.onQueryChanged('مطعم');
    await settle();
    backend.calls[1].c.complete(page([summary(50, 'old page 2')], current: 2, last: 3));
    await more;
    backend.calls[2].c.complete(page([summary(7, 'مطعم')]));
    await settle();

    expect(ctrl.results.map((p) => p.id), [7]);
  });
}
