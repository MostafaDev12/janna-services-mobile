import 'package:flutter/material.dart';

import '../../../core/i18n/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/launch_helpers.dart';

/// Full-width "View Online Menu" button for a provider's optional external
/// menu link. Renders nothing when [url] is null, empty or not http(s).
class ExternalMenuButton extends StatelessWidget {
  const ExternalMenuButton({super.key, required this.url});

  final String? url;

  Future<void> _open(BuildContext context) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final failedText = AppStrings.of(context, 'menu_open_failed');
    final ok = await LaunchHelpers.openExternalWebUrl(url);
    if (!ok) {
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(failedText)));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (LaunchHelpers.safeWebUri(url) == null) return const SizedBox.shrink();

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        key: const ValueKey('external-menu-button'),
        onPressed: () => _open(context),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryLight,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
        // Row children follow the ambient Directionality, so the icons swap
        // sides automatically in Arabic (RTL).
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.menu_book_rounded, size: 20),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                AppStrings.of(context, 'view_online_menu'),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.open_in_new_rounded, size: 18),
          ],
        ),
      ),
    );
  }
}
