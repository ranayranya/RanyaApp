import 'package:flutter/material.dart';
import '../core/l10n/app_strings.dart';
import '../core/theme/viora_theme.dart';
import '../models/viora_models.dart';
import '../state/viora_store.dart';
import '../widgets/sliver_helpers.dart';
import '../widgets/user_chat_helper.dart';
import '../widgets/viora_artwork.dart';

/// Full-screen interactive Story Viewer with progress segments,
/// tap navigation, interactive poll voting, AI Story Recap, and quick reply.
class StoryViewerScreen extends StatefulWidget {
  const StoryViewerScreen({
    super.key,
    required this.initialStoryIndex,
  });

  final int initialStoryIndex;

  @override
  State<StoryViewerScreen> createState() => _StoryViewerScreenState();
}

class _StoryViewerScreenState extends State<StoryViewerScreen>
    with SingleTickerProviderStateMixin {
  late int _storyIdx;
  int _slideIdx = 0;
  bool _showAiSummary = false;
  late final AnimationController _progressCtrl;
  final TextEditingController _replyCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _storyIdx = widget.initialStoryIndex;
    _progressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _nextSlide();
        }
      });
    _progressCtrl.forward();
  }

  @override
  void dispose() {
    _progressCtrl.dispose();
    _replyCtrl.dispose();
    super.dispose();
  }

  void _nextSlide() {
    final store = VioraScope.of(context);
    final stories = store.stories;
    if (_storyIdx >= stories.length) {
      Navigator.pop(context);
      return;
    }
    final current = stories[_storyIdx];
    store.markStoryViewed(current.id);
    if (_slideIdx + 1 < current.slides.length) {
      setState(() => _slideIdx++);
      _progressCtrl.forward(from: 0);
    } else if (_storyIdx + 1 < stories.length) {
      setState(() {
        _storyIdx++;
        _slideIdx = 0;
      });
      _progressCtrl.forward(from: 0);
    } else {
      Navigator.pop(context);
    }
  }

  void _prevSlide() {
    if (_slideIdx > 0) {
      setState(() => _slideIdx--);
      _progressCtrl.forward(from: 0);
    } else if (_storyIdx > 0) {
      setState(() {
        _storyIdx--;
        _slideIdx = 0;
      });
      _progressCtrl.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = VioraScope.of(context);
    final s = AppStrings(store.isArabic);
    final stories = store.stories;
    final collection = stories[_storyIdx.clamp(0, stories.length - 1)];
    final slide = collection.slides[_slideIdx.clamp(0, collection.slides.length - 1)];

    return Scaffold(
      backgroundColor: VioraColors.darkBg,
      body: GestureDetector(
        onLongPressStart: (_) => _progressCtrl.stop(),
        onLongPressEnd: (_) => _progressCtrl.forward(),
        onTapUp: (details) {
          final w = MediaQuery.of(context).size.width;
          if (details.localPosition.dx < w * 0.32) {
            _prevSlide();
          } else {
            _nextSlide();
          }
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedBuilder(
              animation: _progressCtrl,
              builder: (context, _) => VioraMediaView(
                media: slide.media,
                animate: true,
                animationProgress: _progressCtrl.value,
              ),
            ),

            // Top & Bottom readability scrims
            IgnorePointer(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xBB0A0514),
                      Colors.transparent,
                      Colors.transparent,
                      Color(0xDD0A0514),
                    ],
                    stops: [0.0, 0.25, 0.68, 1.0],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),

            SafeArea(
              child: Column(
                children: [
                  // Progress Bars
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                    child: Row(
                      children: List.generate(
                        collection.slides.length,
                        (i) => Expanded(
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 2.5),
                            height: 3.2,
                            decoration: BoxDecoration(
                              color: Colors.white24,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: AnimatedBuilder(
                              animation: _progressCtrl,
                              builder: (context, _) {
                                final fill = i < _slideIdx
                                    ? 1.0
                                    : (i == _slideIdx ? _progressCtrl.value : 0.0);
                                return FractionallySizedBox(
                                  alignment: AlignmentDirectional.centerStart,
                                  widthFactor: fill,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: VioraGradients.aiAura,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Story Header
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      children: [
                        GestureDetector(
                          key: const Key('story_author_avatar'),
                          onTap: () {
                            if (collection.user.id != store.currentUser.id) {
                              _progressCtrl.stop();
                              openChatWithUser(context, collection.user);
                            }
                          },
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              VioraAvatar(
                                  user: collection.user,
                                  radius: 19,
                                  showRing: false),
                              const SizedBox(width: 10),
                            ],
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              if (collection.user.id != store.currentUser.id) {
                                _progressCtrl.stop();
                                openChatWithUser(context, collection.user);
                              }
                            },
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        collection.user.username,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                    ),
                                    VioraCreatorBadges(
                                      isVerified: collection.user.isVerified,
                                      isAiCreator: collection.user.isAiCreator,
                                    ),
                                  ],
                                ),
                                Text(
                                  store.isArabic
                                      ? slide.timeAgoAr
                                      : slide.timeAgoEn,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (collection.user.id != store.currentUser.id) ...[
                          IconButton(
                            key: const Key('story_chat_btn'),
                            tooltip: s.t('محادثة', 'Chat'),
                            icon: const Icon(Icons.chat_bubble_outline_rounded,
                                color: Colors.white, size: 20),
                            onPressed: () {
                              _progressCtrl.stop();
                              openChatWithUser(context, collection.user);
                            },
                          ),
                        ],
                        VioraAiPill(
                          label: s.t('ملخص AI', 'AI Recap'),
                          onTap: () =>
                              setState(() => _showAiSummary = !_showAiSummary),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          icon: const Icon(Icons.close_rounded,
                              color: Colors.white),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),

                  if (_showAiSummary)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                      child: VioraGlassBox(
                        borderRadius: 16,
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            const Icon(Icons.auto_awesome,
                                color: VioraColors.softOrchid, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                store.isArabic
                                    ? slide.aiSummaryAr
                                    : slide.aiSummaryEn,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  const Spacer(),

                  // Interactive Poll Sticker
                  if (slide.poll != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                      child: _StoryPollCard(
                        poll: slide.poll!,
                        isArabic: store.isArabic,
                        onVote: (option) => store.voteStoryPoll(
                            collection.id, slide.id, option),
                      ),
                    ),

                  // Caption
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 10),
                    child: VioraGlassBox(
                      borderRadius: 18,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      child: Text(
                        store.isArabic ? slide.captionAr : slide.captionEn,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),

                  // Quick Reactions & Reply Bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _replyCtrl,
                            style: const TextStyle(color: Colors.white),
                            onTap: () => _progressCtrl.stop(),
                            onSubmitted: (val) {
                              final trimmed = val.trim();
                              if (trimmed.isNotEmpty) {
                                _replyCtrl.clear();
                                if (collection.user.id != store.currentUser.id) {
                                  final th = store
                                      .openOrCreateThread(collection.user);
                                  store.sendDirectMessage(th.id, trimmed);
                                }
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      s.t('تم إرسال ردك في المحادثة 💜',
                                          'Reply sent to chat 💜'),
                                    ),
                                  ),
                                );
                              }
                              _progressCtrl.forward();
                            },
                            decoration: InputDecoration(
                              hintText: s.t('أرسل رداً...', 'Send a reply...'),
                              hintStyle: const TextStyle(color: Colors.white60),
                              filled: true,
                              fillColor: Colors.white.withValues(alpha: 0.12),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 10),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(24),
                                borderSide: const BorderSide(
                                    color: Colors.white24),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(24),
                                borderSide: const BorderSide(
                                    color: Colors.white24),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ...['💜', '🔥', '✨'].map(
                          (emoji) => InkWell(
                            onTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  duration: const Duration(milliseconds: 900),
                                  content: Text(
                                    s.t('تم التفاعل بـ $emoji', 'Reacted $emoji'),
                                  ),
                                ),
                              );
                            },
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 5),
                              child: Text(emoji,
                                  style: const TextStyle(fontSize: 22)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StoryPollCard extends StatelessWidget {
  const _StoryPollCard({
    required this.poll,
    required this.isArabic,
    required this.onVote,
  });

  final StoryPoll poll;
  final bool isArabic;
  final ValueChanged<int> onVote;

  @override
  Widget build(BuildContext context) {
    final total = poll.votesA + poll.votesB;
    final pctA = total == 0 ? 50 : ((poll.votesA / total) * 100).round();
    final pctB = 100 - pctA;
    final voted = poll.userChoice != null;

    return VioraGlassBox(
      borderRadius: 22,
      padding: const EdgeInsets.all(14),
      showGlow: true,
      child: Column(
        children: [
          Text(
            isArabic ? poll.questionAr : poll.questionEn,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 10),
          _PollOptionTile(
            label: isArabic ? poll.optionAAr : poll.optionAEn,
            percent: pctA,
            voted: voted,
            isSelected: poll.userChoice == 0,
            onTap: () => onVote(0),
          ),
          const SizedBox(height: 8),
          _PollOptionTile(
            label: isArabic ? poll.optionBAr : poll.optionBEn,
            percent: pctB,
            voted: voted,
            isSelected: poll.userChoice == 1,
            onTap: () => onVote(1),
          ),
        ],
      ),
    );
  }
}

class _PollOptionTile extends StatelessWidget {
  const _PollOptionTile({
    required this.label,
    required this.percent,
    required this.voted,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final int percent;
  final bool voted;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 42,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? VioraColors.neonMagenta : Colors.white24,
            width: isSelected ? 1.8 : 1,
          ),
        ),
        child: Stack(
          children: [
            if (voted)
              FractionallySizedBox(
                widthFactor: (percent / 100).clamp(0.08, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: VioraGradients.primaryPurple,
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  if (voted)
                    Text(
                      '$percent%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
