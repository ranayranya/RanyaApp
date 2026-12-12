import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/l10n/app_strings.dart';
import '../core/theme/viora_theme.dart';
import '../models/viora_models.dart';
import '../state/viora_store.dart';
import '../widgets/post_card.dart';
import '../widgets/sliver_helpers.dart';
import '../widgets/user_chat_helper.dart';
import '../widgets/viora_artwork.dart';
import 'activity_screen.dart';
import 'direct_messages_screen.dart';
import 'story_viewer_screen.dart';

/// Home Feed showcasing rich Sliver architecture:
/// - CupertinoSliverRefreshControl (purple AI pull-to-refresh)
/// - Stretchable, floating & snapping SliverAppBar with StretchModes
/// - SliverToBoxAdapter Stories Tray + AI Recap
/// - Pinned frosted SliverPersistentHeader filter strip
/// - SliverLayoutBuilder + SliverConstrainedCrossAxis adaptive feed column
/// - SliverList.builder & SliverFillRemaining empty fallback
class HomeFeedScreen extends StatelessWidget {
  const HomeFeedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = VioraScope.of(context);
    final s = AppStrings(store.isArabic);
    final palette = context.viora;
    final posts = store.filteredFeedPosts;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        // 1. Pull-to-refresh Sliver
        CupertinoSliverRefreshControl(
          onRefresh: () async {
            await Future<void>.delayed(const Duration(milliseconds: 650));
          },
          builder: (context, refreshState, pulledExtent,
              refreshTriggerPullDistance, refreshIndicatorExtent) {
            final progress =
                (pulledExtent / refreshTriggerPullDistance).clamp(0.0, 1.0);
            return Center(
              child: Opacity(
                opacity: progress,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        value: refreshState == RefreshIndicatorMode.refresh
                            ? null
                            : progress,
                        strokeWidth: 2.5,
                        color: VioraColors.softOrchid,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      s.t('تحديث موجز الذكاء...', 'Refreshing AI Feed...'),
                      style: TextStyle(
                        color: VioraColors.softOrchid,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),

        // 2. Stretchable Floating & Snapping SliverAppBar
        SliverAppBar(
          floating: true,
          snap: true,
          stretch: true,
          pinned: false,
          expandedHeight: 142,
          backgroundColor: palette.bg.withValues(alpha: 0.9),
          flexibleSpace: FlexibleSpaceBar(
            stretchModes: const [
              StretchMode.zoomBackground,
              StretchMode.blurBackground,
              StretchMode.fadeTitle,
            ],
            background: Stack(
              fit: StackFit.expand,
              children: [
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        VioraColors.deepAmethyst.withValues(alpha: 0.42),
                        palette.bg,
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                    child: _AiDailyBriefCard(
                      title: s.dailyAiBriefTitle,
                      subtitle: s.dailyAiBriefSubtitle,
                      onTap: () => store.setTab(2),
                    ),
                  ),
                ),
              ],
            ),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  gradient: VioraGradients.storyRing,
                  borderRadius: BorderRadius.circular(11),
                  boxShadow: [
                    BoxShadow(
                      color: VioraColors.electricViolet.withValues(alpha: 0.45),
                      blurRadius: 12,
                    ),
                  ],
                ),
                child: const Icon(Icons.auto_awesome,
                    size: 18, color: Colors.white),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: ShaderMask(
                  shaderCallback: (bounds) =>
                      VioraGradients.aiAura.createShader(bounds),
                  child: Text(
                    store.appName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 22,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              key: const Key('home_quick_publish_btn'),
              tooltip: s.t('نشر منشور أو صورة', 'Publish Post or Photo'),
              icon: Icon(Icons.add_box_outlined, color: palette.textPrimary),
              onPressed: () {
                showModalBottomSheet<void>(
                  context: context,
                  backgroundColor: palette.surface,
                  shape: const RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(26)),
                  ),
                  builder: (ctx) => Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: palette.border,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          s.t('إنشاء ونشر محتوى جديد', 'Create & Publish'),
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontWeight: FontWeight.w900,
                            fontSize: 17,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ListTile(
                          key: const Key('quick_publish_device_option'),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          tileColor: palette.elevated,
                          leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              gradient: VioraGradients.primaryPurple,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                                Icons.add_photo_alternate_outlined,
                                color: Colors.white),
                          ),
                          title: Text(
                            s.t('نشر صورة من الجهاز 📷',
                                'Publish Photo from Device 📷'),
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          subtitle: Text(
                            s.t('اختر صورة أو عدة صور من جهازك وانشرها مباشرة',
                                'Pick single or multiple device photos & post live'),
                            style: TextStyle(
                              color: palette.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          onTap: () {
                            Navigator.pop(ctx);
                            store.openComposer(fromDevice: true);
                          },
                        ),
                        const SizedBox(height: 10),
                        ListTile(
                          key: const Key('quick_publish_ai_option'),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          tileColor: palette.elevated,
                          leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              gradient: VioraGradients.aiAura,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.auto_awesome,
                                color: Colors.white),
                          ),
                          title: Text(
                            s.t('توليد ونشر بالذكاء الاصطناعي ✨',
                                'Create & Publish with AI ✨'),
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          subtitle: Text(
                            s.t('صمم لوحة بنفسجية بالذكاء الاصطناعي وانشرها',
                                'Generate purple AI art & publish to feed'),
                            style: TextStyle(
                              color: palette.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          onTap: () {
                            Navigator.pop(ctx);
                            store.openComposer(fromDevice: false);
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            _BadgeIconButton(
              icon: Icons.favorite_border_rounded,
              badgeCount: store.unreadActivityCount,
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ActivityScreen(),
                  ),
                );
              },
            ),
            _BadgeIconButton(
              key: const Key('home_dm_btn'),
              icon: Icons.maps_ugc_outlined,
              badgeCount: store.unreadMessagesCount,
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const DirectMessagesScreen(),
                  ),
                );
              },
            ),
            const SizedBox(width: 6),
          ],
        ),

        // 3. Stories Tray Sliver
        SliverToBoxAdapter(
          child: SizedBox(
            height: 120,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              scrollDirection: Axis.horizontal,
              itemCount: store.stories.length + 1,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                if (index == store.stories.length) {
                  // AI Story Recap Action Card
                  return GestureDetector(
                    onTap: () {
                      showDialog<void>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          backgroundColor: palette.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22),
                            side: BorderSide(color: palette.border),
                          ),
                          title: Row(
                            children: [
                              const Icon(Icons.auto_awesome,
                                  color: VioraColors.softOrchid),
                              const SizedBox(width: 8),
                              Text(s.t('ملخص القصص بالذكاء AI',
                                  'AI Stories Recap')),
                            ],
                          ),
                          content: Text(
                            s.t(
                              '• ليلى شاركت لقطتين لنيون طوكيو وبورتريه بنفسجي.\n• كريم في بث مباشر من استوديو العمارة.\n• نور شاركت قهوة اللافندر الصباحية.\n• عمر التقط غسق العلا الساحر.',
                              '• Layla posted 2 Tokyo neon & rim-light portrait frames.\n• Karim is LIVE from the architectural studio.\n• Noor shared morning lavender latte vibes.\n• Omar captured AlUla violet dusk dunes.',
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: Text(s.t('حسناً', 'Got it')),
                            ),
                          ],
                        ),
                      );
                    },
                    child: Column(
                      children: [
                        Container(
                          width: 66,
                          height: 66,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: palette.elevated,
                            border: Border.all(
                              color: VioraColors.neonMagenta
                                  .withValues(alpha: 0.6),
                              width: 2,
                            ),
                          ),
                          child: const Icon(Icons.summarize_rounded,
                              color: VioraColors.softOrchid, size: 28),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          s.t('ملخص AI', 'AI Recap'),
                          style: TextStyle(
                            color: VioraColors.softOrchid,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final st = store.stories[index];
                final isMe = st.user.id == store.currentUser.id;
                return GestureDetector(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            StoryViewerScreen(initialStoryIndex: index),
                      ),
                    );
                  },
                  child: SizedBox(
                    width: 72,
                    child: Column(
                      children: [
                        VioraAvatar(
                          user: st.user,
                          radius: 30,
                          isViewed: st.isViewed,
                          showAddBadge: isMe,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isMe ? s.yourStory : st.user.username.split('.').first,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 11.5,
                            fontWeight:
                                st.isViewed ? FontWeight.w500 : FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),

        // 4. Pinned Frosted Glass Category Filter Bar
        SliverPersistentHeader(
          pinned: true,
          delegate: VioraPinnedHeaderDelegate(
            minHeight: 54,
            maxHeight: 54,
            builder: (context, shrinkOffset, overlapsContent) {
              return ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Container(
                    decoration: BoxDecoration(
                      color: palette.bg.withValues(alpha: 0.85),
                      border: Border(
                        bottom: BorderSide(
                          color: overlapsContent
                              ? VioraColors.electricViolet.withValues(alpha: 0.3)
                              : palette.border.withValues(alpha: 0.35),
                        ),
                      ),
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 9),
                      child: Row(
                        children: [
                          _FilterChipPill(
                            label: s.filterAll,
                            selected:
                                store.selectedCategory == PostCategory.all,
                            onTap: () => store.setCategory(PostCategory.all),
                          ),
                          _FilterChipPill(
                            label: s.filterComputerScience,
                            icon: Icons.memory_rounded,
                            selected: store.selectedCategory ==
                                PostCategory.computerScience,
                            onTap: () => store.setCategory(
                                PostCategory.computerScience),
                          ),
                          _FilterChipPill(
                            label: s.filterResearchMethod,
                            icon: Icons.menu_book_rounded,
                            selected: store.selectedCategory ==
                                PostCategory.researchMethod,
                            onTap: () => store.setCategory(
                                PostCategory.researchMethod),
                          ),
                          _FilterChipPill(
                            label: s.filterGeneral,
                            selected:
                                store.selectedCategory == PostCategory.general,
                            onTap: () =>
                                store.setCategory(PostCategory.general),
                          ),
                          _FilterChipPill(
                            label: s.filterAiArt,
                            icon: Icons.auto_awesome,
                            selected:
                                store.selectedCategory == PostCategory.aiArt,
                            onTap: () => store.setCategory(PostCategory.aiArt),
                          ),
                          _FilterChipPill(
                            label: s.filterFollowing,
                            selected: store.selectedCategory ==
                                PostCategory.following,
                            onTap: () =>
                                store.setCategory(PostCategory.following),
                          ),
                          _FilterChipPill(
                            label: s.filterFavorites,
                            selected: store.selectedCategory ==
                                PostCategory.favorites,
                            onTap: () =>
                                store.setCategory(PostCategory.favorites),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        // 5. Responsive Constrained Cross-Axis Feed List
        if (posts.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.auto_awesome,
                        size: 52, color: VioraColors.softOrchid),
                    const SizedBox(height: 12),
                    Text(
                      s.noResultsTitle,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: VioraColors.royalPurple,
                      ),
                      onPressed: () => store.setCategory(PostCategory.all),
                      child: Text(s.filterAll),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          SliverLayoutBuilder(
            builder: (context, constraints) {
              final horizontalInset = constraints.crossAxisExtent > 660
                  ? (constraints.crossAxisExtent - 640) / 2
                  : 0.0;
              return SliverPadding(
                padding: EdgeInsets.fromLTRB(
                    horizontalInset, 6, horizontalInset, 96),
                sliver: SliverList.builder(
                  itemCount: posts.length,
                  itemBuilder: (context, index) {
                    final post = posts[index];
                    return PostCard(
                      key: ValueKey(post.id),
                      post: post,
                      onAuthorTap: () {
                        if (post.author.id == store.currentUser.id) {
                          store.setTab(4);
                        } else {
                          openChatWithUser(context, post.author);
                        }
                      },
                      onStoryTap: () {
                        final storyIdx = store.stories
                            .indexWhere((st) => st.user.id == post.author.id);
                        if (storyIdx != -1) {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => StoryViewerScreen(
                                  initialStoryIndex: storyIdx),
                            ),
                          );
                        }
                      },
                    );
                  },
                ),
              );
            },
          ),
      ],
    );
  }
}

class _AiDailyBriefCard extends StatelessWidget {
  const _AiDailyBriefCard({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: VioraGlassBox(
        borderRadius: 18,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        showGlow: true,
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                gradient: VioraGradients.storyRing,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.psychology_rounded,
                  color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded,
                size: 14, color: VioraColors.softOrchid),
          ],
        ),
      ),
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  const _FilterChipPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final palette = context.viora;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        margin: const EdgeInsetsDirectional.only(end: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          gradient: selected ? VioraGradients.primaryPurple : null,
          color: selected ? null : palette.elevated,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? Colors.transparent : palette.border,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: VioraColors.electricViolet.withValues(alpha: 0.4),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon,
                  size: 13.5,
                  color: selected ? Colors.white : VioraColors.softOrchid),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : palette.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BadgeIconButton extends StatelessWidget {
  const _BadgeIconButton({
    super.key,
    required this.icon,
    required this.badgeCount,
    required this.onPressed,
  });

  final IconData icon;
  final int badgeCount;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.viora;
    return IconButton(
      onPressed: onPressed,
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(icon, color: palette.textPrimary, size: 24),
          if (badgeCount > 0)
            Positioned(
              top: -5,
              right: -6,
              child: IgnorePointer(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                  decoration: BoxDecoration(
                    gradient: VioraGradients.storyRing,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: palette.bg, width: 1.4),
                  ),
                  child: Text(
                    badgeCount > 9 ? '9+' : '$badgeCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
