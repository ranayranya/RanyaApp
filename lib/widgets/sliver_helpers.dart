import 'dart:ui';
import 'package:flutter/material.dart';
import '../core/theme/viora_theme.dart';

/// Formats large counts concisely (e.g. 12400 -> 12.4K).
String formatCompactCount(int count, {bool isArabic = false}) {
  if (count >= 1000000) {
    final v = (count / 1000000).toStringAsFixed(1);
    return isArabic ? '$vم' : '${v}M';
  }
  if (count >= 1000) {
    final v = (count / 1000).toStringAsFixed(1);
    return isArabic ? '$vألف' : '${v}K';
  }
  return count.toString();
}

/// Versatile SliverPersistentHeaderDelegate with shrink offset awareness
/// and optional frosted purple glass backdrop.
class VioraPinnedHeaderDelegate extends SliverPersistentHeaderDelegate {
  VioraPinnedHeaderDelegate({
    required this.minHeight,
    required this.maxHeight,
    required this.builder,
  });

  final double minHeight;
  final double maxHeight;
  final Widget Function(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) builder;

  @override
  double get minExtent => minHeight;

  @override
  double get maxExtent => maxHeight < minHeight ? minHeight : maxHeight;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return SizedBox.expand(
      child: builder(context, shrinkOffset, overlapsContent),
    );
  }

  @override
  bool shouldRebuild(covariant VioraPinnedHeaderDelegate oldDelegate) {
    return minHeight != oldDelegate.minHeight ||
        maxHeight != oldDelegate.maxHeight ||
        builder != oldDelegate.builder;
  }
}

/// Sticky section header designed for SliverMainAxisGroup sections.
class VioraStickySectionHeader extends StatelessWidget {
  const VioraStickySectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.icon,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final palette = context.viora;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: palette.bg.withValues(alpha: 0.86),
            border: Border(
              bottom: BorderSide(
                color: palette.border.withValues(alpha: 0.45),
              ),
            ),
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    gradient: VioraGradients.primaryPurple,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 15, color: Colors.white),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 11.5,
                        ),
                      ),
                  ],
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
        ),
      ),
    );
  }
}

/// Verified & AI Creator badges.
class VioraCreatorBadges extends StatelessWidget {
  const VioraCreatorBadges({
    super.key,
    this.isVerified = false,
    this.isAiCreator = false,
    this.size = 15,
  });

  final bool isVerified;
  final bool isAiCreator;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (!isVerified && !isAiCreator) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isVerified) ...[
          const SizedBox(width: 4),
          ShaderMask(
            shaderCallback: (bounds) =>
                VioraGradients.primaryPurple.createShader(bounds),
            child: Icon(
              Icons.verified_rounded,
              size: size,
              color: Colors.white,
            ),
          ),
        ],
        if (isAiCreator) ...[
          const SizedBox(width: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
            decoration: BoxDecoration(
              gradient: VioraGradients.aiAura,
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
              'AI',
              style: TextStyle(
                color: Colors.white,
                fontSize: 9,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.4,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Gradient AI Pill Badge.
class VioraAiPill extends StatelessWidget {
  const VioraAiPill({
    super.key,
    required this.label,
    this.icon = Icons.auto_awesome,
    this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          gradient: VioraGradients.aiAura,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: VioraColors.electricViolet.withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: Colors.white),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
