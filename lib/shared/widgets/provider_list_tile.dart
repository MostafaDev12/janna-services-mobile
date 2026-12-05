import 'package:flutter/material.dart';

import '../../core/i18n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../features/favorites/favorites_service.dart';
import '../../features/providers/provider_details_screen.dart';
import '../models/provider_summary.dart';
import 'app_network_image.dart';
import 'area_chip.dart';

/// Compact, full-width provider row for one-column lists on phones (search
/// results). Same surface, border, radius, favorite toggle and navigation as
/// [ProviderCard], but sized to its content so one result does not leave a
/// half-empty grid row.
class ProviderListTile extends StatelessWidget {
  const ProviderListTile({super.key, required this.provider});

  final ProviderSummary provider;

  @override
  Widget build(BuildContext context) {
    final subtitle = provider.categoryName;
    final description = provider.shortDescription;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ProviderDetailsScreen(slug: provider.slug),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppNetworkImage(
                url: provider.logoUrl ?? provider.coverImageUrl,
                width: 76,
                height: 76,
                borderRadius: BorderRadius.circular(12),
                placeholderIcon: Icons.storefront_outlined,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            provider.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (provider.isFeatured)
                          Tooltip(
                            message: AppStrings.of(context, 'featured'),
                            child: const Padding(
                              padding: EdgeInsetsDirectional.only(start: 4),
                              child: Icon(Icons.star_rounded,
                                  size: 18, color: AppColors.accent),
                            ),
                          ),
                      ],
                    ),
                    if (subtitle != null && subtitle.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    if (description != null && description.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12.5,
                            height: 1.35,
                          ),
                        ),
                      ),
                    const SizedBox(height: 6),
                    AreaChip(areaType: provider.areaType, dense: true),
                  ],
                ),
              ),
              _FavoriteToggle(provider: provider),
            ],
          ),
        ),
      ),
    );
  }
}

class _FavoriteToggle extends StatelessWidget {
  const _FavoriteToggle({required this.provider});

  final ProviderSummary provider;

  @override
  Widget build(BuildContext context) {
    final fav = FavoritesService.instance;
    return AnimatedBuilder(
      animation: fav,
      builder: (_, __) {
        final isFav = fav.isFavorite(provider.id);
        return IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: () => fav.toggle(provider),
          icon: Icon(
            isFav ? Icons.favorite : Icons.favorite_border,
            color: isFav ? AppColors.danger : AppColors.textSecondary,
            size: 20,
          ),
        );
      },
    );
  }
}
