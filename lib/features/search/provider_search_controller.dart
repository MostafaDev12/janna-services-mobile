import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../shared/models/paginated.dart';
import '../../shared/models/provider_summary.dart';

typedef SearchFetcher = Future<Paginated<ProviderSummary>> Function(
  String keyword,
  int page,
);

enum SearchStatus {
  /// Nothing typed yet.
  idle,

  /// Fewer than [ProviderSearchController.minLength] characters typed.
  tooShort,

  /// First page requested (or waiting for the debounce) and nothing to show yet.
  loading,

  /// Results are available (possibly being refreshed — see [isBusy]).
  results,

  /// The request for the current keyword finished with no matches.
  empty,

  /// The request for the current keyword failed.
  error,
}

/// Search state machine used by the search screen.
///
/// - Debounces typing; searches once the trimmed text reaches [minLength].
/// - Every request carries a generation number, so a slow response for an
///   older keyword can never replace the results of a newer one.
/// - "No results" is only reported after the request for the *current*
///   keyword has completed.
/// - Supports retry and loading further pages.
class ProviderSearchController extends ChangeNotifier {
  ProviderSearchController({
    required SearchFetcher fetch,
    this.debounce = const Duration(milliseconds: 350),
    this.minLength = 2,
  }) : _fetch = fetch;

  final SearchFetcher _fetch;
  final Duration debounce;
  final int minLength;

  Timer? _timer;
  int _generation = 0;
  bool _disposed = false;

  String _text = '';
  String _keyword = '';
  bool _pending = false; // debounce running
  bool _loading = false; // first-page request in flight
  bool _loadingMore = false;
  Object? _error;
  Object? _loadMoreError;
  List<ProviderSummary> _results = const [];
  int _page = 0;
  int _lastPage = 0;

  /// The keyword of the last request that was started (trimmed).
  String get keyword => _keyword;
  List<ProviderSummary> get results => _results;
  Object? get error => _error;
  Object? get loadMoreError => _loadMoreError;
  bool get isLoadingMore => _loadingMore;
  bool get hasMore => _page > 0 && _page < _lastPage;

  /// A first-page request is waiting or running.
  bool get isBusy => _pending || _loading;

  SearchStatus get status {
    final trimmed = _text.trim();
    if (trimmed.isEmpty) return SearchStatus.idle;
    if (_length(trimmed) < minLength) return SearchStatus.tooShort;
    if (_error != null && !isBusy) return SearchStatus.error;
    if (_results.isNotEmpty) return SearchStatus.results;
    if (isBusy || _keyword != trimmed) return SearchStatus.loading;
    return SearchStatus.empty;
  }

  static int _length(String s) => s.runes.length;

  /// Called on every keystroke.
  void onQueryChanged(String text) {
    _text = text;
    _timer?.cancel();
    final kw = text.trim();

    if (_length(kw) < minLength) {
      _invalidate();
      _keyword = '';
      _results = const [];
      _error = null;
      _pending = false;
      _loading = false;
      _page = _lastPage = 0;
      _notify();
      return;
    }
    if (kw == _keyword && !_pending && _error == null) {
      // e.g. a trailing space was added: nothing new to ask for.
      _notify();
      return;
    }
    _pending = true;
    _notify();
    _timer = Timer(debounce, () => _start(kw));
  }

  /// Keyboard "search" action: run now, skipping the debounce.
  void submit(String text) {
    _text = text;
    _timer?.cancel();
    final kw = text.trim();
    if (_length(kw) < minLength) {
      onQueryChanged(text);
      return;
    }
    _start(kw);
  }

  /// Re-run the current keyword (Retry button, language change).
  void retry() {
    final kw = _text.trim();
    if (_length(kw) < minLength) return;
    _timer?.cancel();
    _start(kw);
  }

  Future<void> _start(String kw) async {
    final gen = _invalidate();
    _keyword = kw;
    _pending = false;
    _loading = true;
    _error = null;
    _loadMoreError = null;
    _notify();

    try {
      final page = await _fetch(kw, 1);
      if (gen != _generation || _disposed) return; // stale response
      _results = page.items;
      _page = page.currentPage;
      _lastPage = page.lastPage;
    } catch (e) {
      if (gen != _generation || _disposed) return;
      _results = const [];
      _page = _lastPage = 0;
      _error = e;
    }
    _loading = false;
    _notify();
  }

  /// Load the next page (when scrolled near the end).
  Future<void> loadMore() async {
    if (!hasMore || _loadingMore || isBusy) return;
    final gen = _generation;
    final kw = _keyword;
    _loadingMore = true;
    _loadMoreError = null;
    _notify();
    try {
      final page = await _fetch(kw, _page + 1);
      if (gen != _generation || _disposed) return;
      final seen = _results.map((p) => p.id).toSet();
      _results = [
        ..._results,
        ...page.items.where((p) => !seen.contains(p.id)),
      ];
      _page = page.currentPage;
      _lastPage = page.lastPage;
    } catch (e) {
      if (gen != _generation || _disposed) return;
      _loadMoreError = e;
    } finally {
      if (gen == _generation && !_disposed) {
        _loadingMore = false;
        _notify();
      }
    }
  }

  /// Makes every in-flight request stale. Returns the new generation.
  int _invalidate() {
    _loadingMore = false;
    return ++_generation;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
