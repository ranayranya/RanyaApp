import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/l10n/app_strings.dart';
import '../core/theme/viora_theme.dart';
import '../models/viora_models.dart';
import '../state/viora_store.dart';
import '../widgets/sliver_helpers.dart';
import '../widgets/user_chat_helper.dart';
import '../widgets/viora_artwork.dart';

/// Full-screen vertical Reels experience with animated procedural motion,
/// AI Live Auto-Captions, AI Smart Chapters, spinning audio disc, and double-tap burst.
class ReelsScreen extends StatefulWidget {
  const ReelsScreen({super.key});

  @override
  State<ReelsScreen> createState() => _ReelsScreenState();
}

class _ReelsScreenState extends State<ReelsScreen>
    with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  late final AnimationController _motionCtrl;
  bool _isPlaying = true;
  bool _showAiCaptions = true;
  int _activeChapter = 0;

  @override
  void initState() {
    super.initState();
    _motionCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    )..repeat();
  }

  @override
  void dispose() {
    _motionCtrl.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _togglePlay() {
    setState(() {
      _isPlaying = !_isPlaying;
      if (_isPlaying) {
        _motionCtrl.repeat();
      } else {
        _motionCtrl.stop();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = VioraScope.of(context);
    final s = AppStrings(store.isArabic);
    final reels = store.reels;

    return Stack(
      children: [
        PageView.builder(
          controller: _pageController,
          scrollDirection: Axis.vertical,
          itemCount: reels.length,
          onPageChanged: (_) => setState(() => _activeChapter = 0),
          itemBuilder: (context, index) {
            final reel = reels[index];
            return _ReelPage(
              reel: reel,
              motionCtrl: _motionCtrl,
              isPlaying: _isPlaying,
              showAiCaptions: _showAiCaptions,
              activeChapter: _activeChapter,
              onTogglePlay: _togglePlay,
              onSelectChapter: (idx) => setState(() => _activeChapter = idx),
              onToggleCaptions: () =>
                  setState(() => _showAiCaptions = !_showAiCaptions),
            );
          },
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Text(
                  s.navReels,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    shadows: [Shadow(color: Colors.black54, blurRadius: 8)],
                  ),
                ),
                const SizedBox(width: 8),
                VioraAiPill(
                  label: s.aiCaptionsOn,
                  onTap: () =>
                      setState(() => _showAiCaptions = !_showAiCaptions),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.auto_fix_high_rounded,
                      color: Colors.white),
                  tooltip: s.navStudio,
                  onPressed: () => store.setTab(2),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ReelPage extends StatelessWidget {
  const _ReelPage({
    required this.reel,
    required this.motionCtrl,
    required this.isPlaying,
    required this.showAiCaptions,
    required this.activeChapter,
    required this.onTogglePlay,
    required this.onSelectChapter,
    required this.onToggleCaptions,
  });

  final ReelItem reel;
  final AnimationController motionCtrl;
  final bool isPlaying;
  final bool showAiCaptions;
  final int activeChapter;
  final VoidCallback onTogglePlay;
  final ValueChanged<int> onSelectChapter;
  final VoidCallback onToggleCaptions;

  @override
  Widget build(BuildContext context) {
    final store = VioraScope.of(context);
    final s = AppStrings(store.isArabic);
    final captions =
        store.isArabic ? reel.aiCaptionsAr : reel.aiCaptionsEn;
    final chapters =
        store.isArabic ? reel.aiChaptersAr : reel.aiChaptersEn;

    return DoubleTapHeartOverlay(
      onSingleTap: onTogglePlay,
      onDoubleTap: () => store.toggleReelLike(reel.id, forceLike: true),
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: motionCtrl,
            builder: (context, _) => VioraMediaView(
              media: reel.media,
              animate: true,
              animationProgress: motionCtrl.value,
            ),
          ),

          // Readability Gradient Overlay
          IgnorePointer(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0x880A0514),
                    Colors.transparent,
                    Color(0xBB0A0514),
                  ],
                  stops: [0.0, 0.45, 1.0],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),

          if (!isPlaying)
            Center(
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.play_arrow_rounded,
                    color: Colors.white, size: 48),
              ),
            ),

          // Right Side Action Column
          PositionedDirectional(
            end: 14,
            bottom: 96,
            child: Column(
              children: [
                _ReelActionBtn(
                  icon: reel.isLiked
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  label: formatCompactCount(reel.likesCount,
                      isArabic: store.isArabic),
                  color: reel.isLiked ? VioraColors.neonMagenta : Colors.white,
                  onTap: () => store.toggleReelLike(reel.id),
                ),
                const SizedBox(height: 16),
                _ReelActionBtn(
                  icon: Icons.chat_bubble_outline_rounded,
                  label: formatCompactCount(reel.commentsCount,
                      isArabic: store.isArabic),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          s.t('تم فتح تعليقات الريل 💬', 'Reel comments opened 💬'),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),
                _ReelActionBtn(
                  icon: Icons.auto_fix_high_rounded,
                  label: s.aiRemix,
                  color: VioraColors.softOrchid,
                  onTap: () => store.setStudioRemixPrompt(
                      store.isArabic ? reel.titleAr : reel.titleEn),
                ),
                const SizedBox(height: 16),
                _ReelActionBtn(
                  icon: reel.isSaved
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  label: s.t('حفظ', 'Save'),
                  color: reel.isSaved ? VioraColors.softOrchid : Colors.white,
                  onTap: () => store.toggleReelSave(reel.id),
                ),
                const SizedBox(height: 18),
                // Spinning Vinyl Audio Disc
                AnimatedBuilder(
                  animation: motionCtrl,
                  builder: (_, child) => Transform.rotate(
                    angle: motionCtrl.value * math.pi * 2,
                    child: child,
                  ),
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: VioraGradients.storyRing,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(Icons.music_note_rounded,
                        color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
          ),

          // Bottom Info + AI Captions + Smart Chapters
          PositionedDirectional(
            start: 16,
            end: 82,
            bottom: 92,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showAiCaptions)
                  AnimatedBuilder(
                    animation: motionCtrl,
                    builder: (context, _) {
                      final capIdx = ((motionCtrl.value * captions.length)
                              .floor() +
                          activeChapter) %
                          captions.length;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: VioraGlassBox(
                          borderRadius: 14,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.closed_caption_rounded,
                                  color: VioraColors.softOrchid, size: 16),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  captions[capIdx],
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),

                // Smart Chapters
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List.generate(chapters.length, (i) {
                      final selected = i == activeChapter;
                      return GestureDetector(
                        onTap: () => onSelectChapter(i),
                        child: Container(
                          margin: const EdgeInsetsDirectional.only(end: 6),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            gradient:
                                selected ? VioraGradients.primaryPurple : null,
                            color: selected
                                ? null
                                : Colors.black.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: Text(
                            '${i + 1}. ${chapters[i]}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 10),

                // Author & Follow
                Row(
                  children: [
                    VioraAvatar(
                      user: reel.author,
                      radius: 18,
                      showRing: false,
                      onTap: () => openChatWithUser(context, reel.author),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: GestureDetector(
                        onTap: () => openChatWithUser(context, reel.author),
                        child: Text(
                          '@${reel.author.username}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                    VioraCreatorBadges(
                      isVerified: reel.author.isVerified,
                      isAiCreator: reel.author.isAiCreator,
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white54),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 2),
                        minimumSize: Size.zero,
                      ),
                      onPressed: () => store.toggleFollowUser(reel.author.id),
                      child: Text(
                        reel.author.isFollowing ? s.following : s.follow,
                        style: const TextStyle(fontSize: 11.5),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  store.isArabic ? reel.captionAr : reel.captionEn,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.graphic_eq_rounded,
                        color: VioraColors.softOrchid, size: 16),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${reel.audioTitle} • ${formatCompactCount(reel.viewsCount, isArabic: store.isArabic)} ${s.t("مشاهدة", "views")}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Bottom Progress Line
          Positioned(
            left: 0,
            right: 0,
            bottom: 82,
            child: AnimatedBuilder(
              animation: motionCtrl,
              builder: (_, __) => LinearProgressIndicator(
                value: motionCtrl.value,
                minHeight: 2.5,
                backgroundColor: Colors.white12,
                valueColor:
                    const AlwaysStoppedAnimation(VioraColors.neonMagenta),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReelActionBtn extends StatelessWidget {
  const _ReelActionBtn({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = Colors.white,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.35),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white12),
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(height: 4),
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
    );
  }
}

