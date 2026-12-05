import 'package:flutter/material.dart';

import '../../core/i18n/app_strings.dart';
import '../../core/i18n/locale_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../shared/widgets/empty_view.dart';
import '../../shared/widgets/error_view.dart';
import '../../shared/widgets/loading_view.dart';
import '../../shared/widgets/provider_card.dart';
import '../../shared/widgets/provider_list_tile.dart';
import 'provider_search_controller.dart';
import 'search_repository.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.fetch, this.debounce});

  /// Test hook; defaults to [SearchRepository.search].
  final SearchFetcher? fetch;

  /// Test hook; defaults to 350 ms.
  final Duration? debounce;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _text = TextEditingController();
  late final ProviderSearchController _search;

  @override
  void initState() {
    super.initState();
    final repo = SearchRepository();
    _search = ProviderSearchController(
      fetch: widget.fetch ?? (kw, page) => repo.search(kw, page: page),
      debounce: widget.debounce ?? const Duration(milliseconds: 350),
    );
    LocaleService.instance.addListener(_onLocaleChanged);
  }

  @override
  void dispose() {
    LocaleService.instance.removeListener(_onLocaleChanged);
    _search.dispose();
    _text.dispose();
    super.dispose();
  }

  /// Re-run the current keyword so names come back in the new language.
  void _onLocaleChanged() {
    if (mounted) _search.retry();
  }

  bool _onScroll(ScrollNotification n) {
    // After a failed page load, wait for the Retry button instead of
    // re-requesting on every scroll event.
    if (n.metrics.extentAfter < 400 && _search.loadMoreError == null) {
      _search.loadMore();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          key: const ValueKey('search-field'),
          controller: _text,
          autofocus: true,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: AppStrings.of(context, 'search_hint'),
            border: InputBorder.none,
            isDense: true,
            contentPadding: EdgeInsets.zero,
            fillColor: Colors.transparent,
            filled: false,
          ),
          onChanged: _search.onQueryChanged,
          onSubmitted: _search.submit,
        ),
        actions: [
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _text,
            builder: (_, value, __) => value.text.isEmpty
                ? const SizedBox.shrink()
                : IconButton(
                    icon: const Icon(Icons.clear_rounded),
                    tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
                    onPressed: () {
                      _text.clear();
                      _search.onQueryChanged('');
                    },
                  ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: ListenableBuilder(
            listenable: _search,
            builder: (_, __) => SizedBox(
              height: 2,
              // Thin bar while refreshing results that are already on screen.
              child: _search.isBusy && _search.status == SearchStatus.results
                  ? const LinearProgressIndicator(
                      minHeight: 2,
                      color: AppColors.primaryLight,
                      backgroundColor: Colors.transparent,
                    )
                  : null,
            ),
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: _search,
        builder: (context, _) => _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    switch (_search.status) {
      case SearchStatus.idle:
        return EmptyView(
          title: AppStrings.of(context, 'find_something'),
          message: AppStrings.of(context, 'find_something_hint'),
          icon: Icons.search_rounded,
        );
      case SearchStatus.tooShort:
        return EmptyView(
          title: AppStrings.of(context, 'find_something'),
          message: AppStrings.of(context, 'search_min_chars'),
          icon: Icons.search_rounded,
        );
      case SearchStatus.loading:
        return const LoadingView();
      case SearchStatus.error:
        return ErrorView(error: _search.error, onRetry: _search.retry);
      case SearchStatus.empty:
        return EmptyView(
          title: AppStrings.of(context, 'no_results'),
          message: context.trf('no_results_for', {'q': _search.keyword}),
          icon: Icons.search_off_rounded,
        );
      case SearchStatus.results:
        return _buildResults(context);
    }
  }

  Widget _buildResults(BuildContext context) {
    final results = _search.results;
    final footer = _Footer(controller: _search);

    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;

          // Phones: one column of compact rows, sized to their content.
          if (!isTabletWidth(w)) {
            return ListView.separated(
              key: const ValueKey('search-results-list'),
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              itemCount: results.length + 1,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) => i == results.length
                  ? footer
                  : ProviderListTile(provider: results[i]),
            );
          }

          // Tablets: the existing responsive card grid.
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppBreakpoints.maxContent),
              child: CustomScrollView(
                key: const ValueKey('search-results-grid'),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.all(12),
                    sliver: SliverGrid(
                      gridDelegate: providerGridDelegate(w),
                      delegate: SliverChildBuilderDelegate(
                        (_, i) => ProviderCard(provider: results[i]),
                        childCount: results.length,
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(child: footer),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Loading / retry row under the results when more pages exist.
class _Footer extends StatelessWidget {
  const _Footer({required this.controller});

  final ProviderSearchController controller;

  @override
  Widget build(BuildContext context) {
    if (controller.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    if (controller.loadMoreError != null) {
      return Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            Text(
              AppStrings.of(context, 'load_more_failed'),
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            TextButton(
              onPressed: controller.loadMore,
              child: Text(AppStrings.of(context, 'retry')),
            ),
          ],
        ),
      );
    }
    return const SizedBox.shrink();
  }
}
