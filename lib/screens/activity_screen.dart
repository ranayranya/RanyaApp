import 'package:flutter/material.dart';
import '../core/l10n/app_strings.dart';
import '../core/theme/viora_theme.dart';
import '../models/viora_models.dart';
import '../state/viora_store.dart';
import '../widgets/sliver_helpers.dart';
import '../widgets/user_chat_helper.dart';
import '../widgets/viora_artwork.dart';

/// Activity & AI Notifications screen using:
/// - SliverAppBar (pinned & stretchable)
/// - SliverMainAxisGroup per time section
/// - Sticky SliverPersistentHeader headers
/// - SliverFixedExtentList for crisp performant notification rows
class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = VioraScope.of(context);
    final s = AppStrings(store.isArabic);
    final palette = context.viora;

    final todayItems = store.activities
        .where((a) => a.group == ActivityGroup.today)
        .toList();
    final weekItems = store.activities
        .where((a) => a.group == ActivityGroup.thisWeek)
        .toList();
    final suggestions = store.activities
        .where((a) => a.group == ActivityGroup.suggestions)
        .toList();

    return Scaffold(
      backgroundColor: palette.bg,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverAppBar(
            pinned: true,
            stretch: true,
            expandedHeight: 108,
            backgroundColor: palette.bg,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                s.activityTitle,
                style: TextStyle(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w900,
                  fontSize: 17,
                ),
              ),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      VioraColors.royalPurple.withValues(alpha: 0.35),
                      palette.bg,
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: store.markAllActivitiesRead,
                child: Text(
                  s.t('قراءة الكل', 'Mark read'),
                  style: const TextStyle(
                    color: VioraColors.softOrchid,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),

          if (todayItems.isNotEmpty)
            _buildGroup(
              context,
              title: s.t('اليوم', 'Today'),
              icon: Icons.bolt_rounded,
              items: todayItems,
              store: store,
              s: s,
            ),

          if (weekItems.isNotEmpty)
            _buildGroup(
              context,
              title: s.t('هذا الأسبوع', 'This Week'),
              icon: Icons.calendar_today_rounded,
              items: weekItems,
              store: store,
              s: s,
            ),

          if (suggestions.isNotEmpty)
            _buildGroup(
              context,
              title: s.t('اقتراحات الذكاء لك ✨', 'AI Suggested Creators ✨'),
              icon: Icons.auto_awesome,
              items: suggestions,
              store: store,
              s: s,
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 36)),
        ],
      ),
    );
  }

  Widget _buildGroup(
    BuildContext context, {
    required String title,
    required IconData icon,
    required List<ActivityNotification> items,
    required VioraStore store,
    required AppStrings s,
  }) {
    final palette = context.viora;
    return SliverMainAxisGroup(
      slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: VioraPinnedHeaderDelegate(
            minHeight: 46,
            maxHeight: 46,
            builder: (_, __, ___) => VioraStickySectionHeader(
              title: title,
              icon: icon,
            ),
          ),
        ),
        SliverFixedExtentList(
          itemExtent: 82,
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final act = items[index];
              return Container(
                margin:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: act.isUnread
                      ? VioraColors.royalPurple.withValues(alpha: 0.14)
                      : palette.card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: act.isUnread
                        ? VioraColors.electricViolet.withValues(alpha: 0.45)
                        : palette.border.withValues(alpha: 0.55),
                  ),
                ),
                child: Row(
                  children: [
                    VioraAvatar(
                      user: act.user,
                      radius: 22,
                      onTap: () => openChatWithUser(context, act.user),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            store.isArabic ? act.messageAr : act.messageEn,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontSize: 12.8,
                              fontWeight: act.isUnread
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            store.isArabic ? act.timeAgoAr : act.timeAgoEn,
                            style: TextStyle(
                              color: palette.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (act.type == ActivityType.followRequest)
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: act.isAccepted
                              ? palette.elevated
                              : VioraColors.royalPurple,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          minimumSize: Size.zero,
                        ),
                        onPressed: act.isAccepted
                            ? null
                            : () => store.acceptFollowRequest(act.id),
                        child: Text(
                          act.isAccepted
                              ? s.t('مقبول ✓', 'Accepted ✓')
                              : s.t('تأكيد', 'Confirm'),
                          style: const TextStyle(fontSize: 12),
                        ),
                      )
                    else if (act.type == ActivityType.follow)
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                              color: VioraColors.electricViolet),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          minimumSize: Size.zero,
                        ),
                        onPressed: () => store.toggleFollowUser(act.user.id),
                        child: Text(
                          act.user.isFollowing ? s.following : s.follow,
                          style: const TextStyle(
                            color: VioraColors.softOrchid,
                            fontSize: 12,
                          ),
                        ),
                      )
                    else if (act.thumbnailAsset != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(
                          act.thumbnailAsset!,
                          width: 46,
                          height: 46,
                          fit: BoxFit.cover,
                        ),
                      ),
                  ],
                ),
              );
            },
            childCount: items.length,
          ),
        ),
      ],
    );
  }
}
