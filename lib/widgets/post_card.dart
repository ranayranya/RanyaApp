import 'package:flutter/material.dart';
import '../core/l10n/app_strings.dart';
import '../core/theme/viora_theme.dart';
import '../models/viora_models.dart';
import '../state/viora_store.dart';
import 'comments_sheet.dart';
import 'sliver_helpers.dart';
import 'user_chat_helper.dart';
import 'viora_artwork.dart';

/// Full Instagram-grade Post Card enhanced with AI Vision breakdown,
/// carousel pagination, pinch-zoom, double-tap burst, collections, and AI translate.
class PostCard extends StatefulWidget {
  const PostCard({
    super.key,
    required this.post,
    this.onAuthorTap,
    this.onStoryTap,
  });

  final PostItem post;
  final VoidCallback? onAuthorTap;
  final VoidCallback? onStoryTap;

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  final PageController _pageController = PageController();
  int _currentSlide = 0;
  bool _showAiOverlay = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _showAiVisionSheet(BuildContext context, PostItem post) {
    final store = VioraScope.of(context);
    final s = AppStrings(store.isArabic);
    final palette = context.viora;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(
            color: VioraColors.electricViolet.withValues(alpha: 0.45),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.border,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: VioraGradients.aiAura,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.auto_awesome,
                        color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.t('تحليل الرؤية الذكية • Viora Vision',
                              'Viora Vision AI Breakdown'),
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          post.aiModel,
                          style: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                s.t('الوصف البصري الذكي (Alt-Text)', 'AI Scene Understanding'),
                style: TextStyle(
                  color: VioraColors.softOrchid,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                store.isArabic ? post.aiAltTextAr : post.aiAltTextEn,
                style: TextStyle(color: palette.textPrimary, fontSize: 14),
              ),
              const SizedBox(height: 14),
              Text(
                s.t('البرومبت / الوصفة الإبداعية', 'Creative Prompt Recipe'),
                style: TextStyle(
                  color: VioraColors.softOrchid,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: palette.elevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: palette.border),
                ),
                child: Text(
                  post.aiPrompt,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 12.5,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                s.t('لوحة الألوان المستخرجة تلقائياً',
                    'Extracted Color Harmony'),
                style: TextStyle(
                  color: VioraColors.softOrchid,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: post.aiPalette.map((color) {
                  final r = (color.r * 255).round().toRadixString(16).padLeft(2, '0');
                  final g = (color.g * 255).round().toRadixString(16).padLeft(2, '0');
                  final b = (color.b * 255).round().toRadixString(16).padLeft(2, '0');
                  final hex = '#$r$g$b'.toUpperCase();
                  return Expanded(
                    child: Container(
                      margin: const EdgeInsetsDirectional.only(end: 8),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.2)),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        hex,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          shadows: [
                            Shadow(color: Colors.black54, blurRadius: 4)
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: VioraColors.royalPurple,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.auto_fix_high_rounded),
                  label: Text(
                    s.t('إعادة توليد / ريمكس في استوديو AI ✨',
                        'Remix this Prompt in AI Studio ✨'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    store.setStudioRemixPrompt(post.aiPrompt);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showShareSheet(BuildContext context, PostItem post) {
    final store = VioraScope.of(context);
    final s = AppStrings(store.isArabic);
    final palette = context.viora;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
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
              s.t('مشاركة المنشور سريعاً', 'Quick Share to Friends'),
              style: TextStyle(
                color: palette.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 92,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: store.creators.length,
                separatorBuilder: (_, __) => const SizedBox(width: 14),
                itemBuilder: (_, idx) {
                  final u = store.creators[idx];
                  return GestureDetector(
                    onTap: () {
                      Navigator.pop(ctx);
                      final thread = store.openOrCreateThread(u);
                      store.sendDirectMessage(
                        thread.id,
                        store.isArabic
                            ? 'ألقِ نظرة على هذا المنشور من @${post.author.username} 💜'
                            : 'Check out this post by @${post.author.username} 💜',
                        sharedPostTitle:
                            store.isArabic ? post.captionAr : post.captionEn,
                        sharedPostAsset: post.mediaItems.first.assetPath,
                      );
                      openChatWithUser(context, u);
                    },
                    child: Column(
                      children: [
                        VioraAvatar(user: u, radius: 26, showRing: false),
                        const SizedBox(height: 6),
                        Text(
                          u.username.split('.').first,
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.link_rounded,
                  color: VioraColors.softOrchid),
              title: Text(s.t('نسخ رابط المنشور', 'Copy Post Link')),
              onTap: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(s.copiedLink)));
              },
            ),
            ListTile(
              leading: const Icon(Icons.auto_awesome,
                  color: VioraColors.neonMagenta),
              title: Text(s.t('مشاركة في قصتك بلمسة AI',
                  'Add to Your Story with AI Frame')),
              onTap: () {
                Navigator.pop(ctx);
                store.publishAiCreation(
                  prompt: post.aiPrompt,
                  captionAr: 'إعادة مشاركة من @${post.author.username} 💜',
                  captionEn: 'Reposted from @${post.author.username} 💜',
                  style: post.mediaItems.first.generativeStyle,
                  palette: post.aiPalette,
                  aspectRatio: 9 / 16,
                  hashtags: post.hashtags,
                  asStory: true,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = VioraScope.of(context);
    final s = AppStrings(store.isArabic);
    final palette = context.viora;
    final post = widget.post;
    final isTranslated = store.isPostTranslated(post.id);

    final mainCaption = store.isArabic
        ? (isTranslated ? post.captionEn : post.captionAr)
        : (isTranslated ? post.captionAr : post.captionEn);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: palette.border.withValues(alpha: 0.75),
        ),
        boxShadow: [
          BoxShadow(
            color: palette.glowColor.withValues(alpha: 0.14),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Post Header
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 10, 10),
            child: Row(
              children: [
                VioraAvatar(
                  key: Key('post_avatar_${post.id}'),
                  user: post.author,
                  radius: 21,
                  onTap: () => showUserAvatarSheet(
                    context,
                    post.author,
                    onWatchStory: widget.onStoryTap,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: GestureDetector(
                    onTap: widget.onAuthorTap ??
                        () => openChatWithUser(context, post.author),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                store.isArabic
                                    ? post.author.displayNameAr
                                    : post.author.displayNameEn,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: palette.textPrimary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                ),
                              ),
                            ),
                            VioraCreatorBadges(
                              isVerified: post.author.isVerified,
                              isAiCreator: post.author.isAiCreator,
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${store.isArabic ? post.locationAr : post.locationEn} • ${store.isArabic ? post.timeAgoAr : post.timeAgoEn}',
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
                ),
                if (post.author.id != store.currentUser.id)
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      backgroundColor: post.author.isFollowing
                          ? palette.elevated
                          : VioraColors.royalPurple.withValues(alpha: 0.2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: post.author.isFollowing
                              ? palette.border
                              : VioraColors.electricViolet,
                        ),
                      ),
                    ),
                    onPressed: () => store.toggleFollowUser(post.author.id),
                    child: Text(
                      post.author.isFollowing ? s.following : s.follow,
                      style: TextStyle(
                        color: post.author.isFollowing
                            ? palette.textSecondary
                            : VioraColors.softOrchid,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                IconButton(
                  icon: Icon(Icons.more_horiz_rounded,
                      color: palette.textSecondary),
                  onPressed: () => _showAiVisionSheet(context, post),
                ),
              ],
            ),
          ),

          // Media Carousel with Pinch-Zoom, Double Tap Heart & Floating AI Vision Pill
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: AspectRatio(
                aspectRatio: post.aspectRatio.clamp(0.75, 1.35),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    DoubleTapHeartOverlay(
                      onDoubleTap: () =>
                          store.togglePostLike(post.id, forceLike: true),
                      onSingleTap: () =>
                          setState(() => _showAiOverlay = !_showAiOverlay),
                      child: PageView.builder(
                        controller: _pageController,
                        itemCount: post.mediaItems.length,
                        onPageChanged: (index) =>
                            setState(() => _currentSlide = index),
                        itemBuilder: (context, idx) {
                          return InteractiveViewer(
                            minScale: 1.0,
                            maxScale: 2.5,
                            child: VioraMediaView(media: post.mediaItems[idx]),
                          );
                        },
                      ),
                    ),

                    // Top-left AI Generated badge
                    if (post.isAiGenerated)
                      Positioned(
                        top: 12,
                        left: 12,
                        child: VioraAiPill(
                          label: s.aiVision,
                          onTap: () => _showAiVisionSheet(context, post),
                        ),
                      ),

                    // Top-right Carousel index badge
                    if (post.mediaItems.length > 1)
                      Positioned(
                        top: 12,
                        right: 12,
                        child: VioraGlassBox(
                          borderRadius: 14,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          child: Text(
                            '${_currentSlide + 1}/${post.mediaItems.length}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),

                    // Tap-revealed AI Scene Breakdown Overlay
                    if (_showAiOverlay)
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 12,
                        child: VioraGlassBox(
                          borderRadius: 18,
                          padding: const EdgeInsets.all(12),
                          showGlow: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.auto_awesome,
                                      size: 14, color: VioraColors.softOrchid),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      post.aiModel,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () =>
                                        _showAiVisionSheet(context, post),
                                    child: Text(
                                      s.aiRemix,
                                      style: const TextStyle(
                                        color: VioraColors.neonMagenta,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                store.isArabic
                                    ? post.aiAltTextAr
                                    : post.aiAltTextEn,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11.5,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  ...post.aiPalette.map(
                                    (c) => Container(
                                      width: 18,
                                      height: 18,
                                      margin: const EdgeInsetsDirectional.only(
                                          end: 6),
                                      decoration: BoxDecoration(
                                        color: c,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                            color: Colors.white54, width: 1),
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  ...(store.isArabic
                                          ? post.aiMoodTagsAr
                                          : post.aiMoodTagsEn)
                                      .take(2)
                                      .map(
                                        (tag) => Container(
                                          margin:
                                              const EdgeInsetsDirectional.only(
                                                  start: 5),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: Colors.white
                                                .withValues(alpha: 0.14),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            tag,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),

          // Carousel Dots
          if (post.mediaItems.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  post.mediaItems.length,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: _currentSlide == i ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      gradient: _currentSlide == i
                          ? VioraGradients.primaryPurple
                          : null,
                      color: _currentSlide == i ? null : palette.border,
                    ),
                  ),
                ),
              ),
            ),

          // Action Row
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 2),
            child: Row(
              children: [
                _AnimatedLikeButton(
                  isLiked: post.isLiked,
                  onTap: () => store.togglePostLike(post.id),
                ),
                IconButton(
                  icon: Icon(Icons.mode_comment_outlined,
                      color: palette.textPrimary, size: 23),
                  onPressed: () => showCommentsSheet(context, post),
                ),
                IconButton(
                  icon: Icon(Icons.send_rounded,
                      color: palette.textPrimary, size: 22),
                  onPressed: () => _showShareSheet(context, post),
                ),
                const SizedBox(width: 4),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _showAiVisionSheet(context, post),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: palette.elevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: VioraColors.softOrchid.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.palette_outlined,
                            size: 14, color: VioraColors.softOrchid),
                        const SizedBox(width: 4),
                        Text(
                          s.aiVision,
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: Icon(
                    post.isBookmarked
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: post.isBookmarked
                        ? VioraColors.softOrchid
                        : palette.textPrimary,
                    size: 25,
                  ),
                  onPressed: () {
                    store.togglePostBookmark(post.id);
                    if (!post.isBookmarked) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(s.savedToCollection)),
                      );
                    }
                  },
                ),
              ],
            ),
          ),

          // Likes, Caption, Hashtags & AI Translate
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${formatCompactCount(post.likesCount, isArabic: store.isArabic)} ${s.likesLabel} • ${post.likedBySample.join('، ')}',
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
                RichText(
                  text: TextSpan(
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 13.8,
                      height: 1.45,
                    ),
                    children: [
                      TextSpan(
                        text: '${post.author.username}  ',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      TextSpan(text: mainCaption),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: post.hashtags
                      .map(
                        (tag) => Text(
                          tag,
                          style: const TextStyle(
                            color: VioraColors.softOrchid,
                            fontWeight: FontWeight.w600,
                            fontSize: 12.5,
                          ),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => showCommentsSheet(context, post),
                        child: Text(
                          post.comments.isEmpty
                              ? s.addCommentHint
                              : '${s.viewAllComments} (${post.comments.length})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => store.togglePostTranslation(post.id),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.translate_rounded,
                              size: 13, color: VioraColors.softOrchid),
                          const SizedBox(width: 4),
                          Text(
                            isTranslated
                                ? s.t('عرض الأصل', 'Show Original')
                                : s.aiTranslate,
                            style: const TextStyle(
                              color: VioraColors.softOrchid,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AnimatedLikeButton extends StatefulWidget {
  const _AnimatedLikeButton({required this.isLiked, required this.onTap});
  final bool isLiked;
  final VoidCallback onTap;

  @override
  State<_AnimatedLikeButton> createState() => _AnimatedLikeButtonState();
}

class _AnimatedLikeButtonState extends State<_AnimatedLikeButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    lowerBound: 0.85,
    upperBound: 1.25,
    value: 1.0,
  );

  @override
  void didUpdateWidget(covariant _AnimatedLikeButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isLiked != widget.isLiked && widget.isLiked) {
      _ctrl.forward(from: 0.85).then((_) {
        if (mounted) _ctrl.reverse();
      });
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.viora;
    return ScaleTransition(
      scale: _ctrl,
      child: IconButton(
        icon: Icon(
          widget.isLiked
              ? Icons.favorite_rounded
              : Icons.favorite_border_rounded,
          color: widget.isLiked ? VioraColors.neonMagenta : palette.textPrimary,
          size: 25,
        ),
        onPressed: widget.onTap,
      ),
    );
  }
}
