import 'package:flutter/material.dart';

import '../config/api_config.dart';
import '../core/app_theme.dart';
import 'google_top_loading_bar.dart';

class AppTabHeader extends StatelessWidget {
  final String title;
  final String? badgeLabel;
  final String initials;
  final String? avatarPath;
  final List<Widget> actions;
  final bool isLoading;
  final VoidCallback? onProfileTap;

  const AppTabHeader({
    super.key,
    required this.title,
    this.badgeLabel,
    required this.initials,
    this.avatarPath,
    this.actions = const [],
    this.isLoading = false,
    this.onProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    final avatarUrl = ApiConfig.storageUrl(avatarPath);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.brandBlue,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Text(
                      'F',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: AppColors.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.h2,
                    ),
                    if (badgeLabel != null)
                      Text(
                        badgeLabel!,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                          letterSpacing: 0.5,
                        ),
                      ),
                  ],
                ),
              ),
              ...actions,
              const SizedBox(width: 6),
              InkWell(
                onTap: onProfileTap,
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.verifiedBg,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.primary.withAlpha(70)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  alignment: Alignment.center,
                  child: avatarUrl != null
                      ? Image.network(
                          avatarUrl,
                          width: 36,
                          height: 36,
                          cacheWidth: 120,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Text(
                            initials,
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        )
                      : Text(
                          initials,
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
        GoogleTopLoadingBar(isLoading: isLoading),
      ],
    );
  }
}
