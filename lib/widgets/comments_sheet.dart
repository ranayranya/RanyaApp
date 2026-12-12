import 'package:flutter/material.dart';
import '../core/l10n/app_strings.dart';
import '../core/theme/viora_theme.dart';
import '../models/viora_models.dart';
import '../state/viora_store.dart';
import 'user_chat_helper.dart';

/// Opens a rich Sliver-powered comments sheet with SliverAnimatedList & AI smart replies.
Future<void> showCommentsSheet(BuildContext context, PostItem post) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _CommentsBottomSheet(postId: post.id),
  );
}

class _CommentsBottomSheet extends StatefulWidget {
  const _CommentsBottomSheet({required this.postId});
  final String postId;

  @override
  State<_CommentsBottomSheet> createState() => _CommentsBottomSheetState();
}

class _CommentsBottomSheetState extends State<_CommentsBottomSheet> {
  final TextEditingController _controller = TextEditingController();
  final GlobalKey<SliverAnimatedListState> _listKey =
      GlobalKey<SliverAnimatedListState>();
  int _lastKnownCount = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submitComment(VioraStore store, String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    store.addComment(widget.postId, trimmed);
    _controller.clear();
    _listKey.currentState?.insertItem(
      0,
      duration: const Duration(milliseconds: 350),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = VioraScope.of(context);
    final s = AppStrings(store.isArabic);
    final palette = context.viora;
    final post = store.allPosts.firstWhere(
      (p) => p.id == widget.postId,
      orElse: () => store.allPosts.first,
    );
    final comments = post.comments;
    if (_lastKnownCount == 0 && comments.isNotEmpty) {
      _lastKnownCount = comments.length;
    }
    final smartReplies = store.generateSmartCommentSuggestions(post);

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.94,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: palette.border),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 44,
                height: 4.5,
                decoration: BoxDecoration(
                  color: palette.border,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              Expanded(
                child: CustomScrollView(
                  controller: scrollController,
                  slivers: [
                    SliverAppBar(
                      pinned: true,
                      automaticallyImplyLeading: false,
                      backgroundColor: palette.surface,
                      title: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            s.t('التعليقات (${comments.length})',
                                'Comments (${comments.length})'),
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (store.aiCopilotEnabled)
                      SliverToBoxAdapter(
                        child: Container(
                          margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: palette.elevated,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: VioraColors.electricViolet
                                  .withValues(alpha: 0.35),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.auto_awesome,
                                      size: 15, color: VioraColors.softOrchid),
                                  const SizedBox(width: 6),
                                  Text(
                                    s.t('اقتراحات تعليق ذكية AI',
                                        'AI Smart Comment Picks'),
                                    style: TextStyle(
                                      color: palette.textPrimary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: smartReplies
                                    .map(
                                      (reply) => ActionChip(
                                        backgroundColor: palette.card,
                                        side: BorderSide(
                                          color: VioraColors.softOrchid
                                              .withValues(alpha: 0.3),
                                        ),
                                        label: Text(
                                          reply,
                                          style: TextStyle(
                                            color: palette.textPrimary,
                                            fontSize: 11.5,
                                          ),
                                        ),
                                        onPressed: () =>
                                            _submitComment(store, reply),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (comments.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.chat_bubble_outline_rounded,
                                  size: 46,
                                  color: VioraColors.softOrchid
                                      .withValues(alpha: 0.6)),
                              const SizedBox(height: 10),
                              Text(
                                s.t('كن أول من يترك تعليقاً بنفسجياً 💜',
                                    'Be the first to drop a comment 💜'),
                                style: TextStyle(color: palette.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      SliverAnimatedList(
                        key: _listKey,
                        initialItemCount: comments.length,
                        itemBuilder: (context, index, animation) {
                          if (index >= comments.length) {
                            return const SizedBox.shrink();
                          }
                          final c = comments[index];
                          return SizeTransition(
                            sizeFactor: animation,
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 6),
                              leading: GestureDetector(
                                onTap: () {
                                  final peer = store.resolveUserByHandle(
                                    c.authorHandle,
                                    fallbackName: c.authorName,
                                    fallbackAvatar: c.avatarAsset,
                                    fallbackColors: c.avatarColors,
                                  );
                                  Navigator.pop(context);
                                  openChatWithUser(context, peer);
                                },
                                child: CircleAvatar(
                                  radius: 20,
                                  backgroundColor: palette.elevated,
                                  backgroundImage: c.avatarAsset != null
                                      ? AssetImage(c.avatarAsset!)
                                      : null,
                                  child: c.avatarAsset == null
                                      ? Text(c.authorName.characters.first)
                                      : null,
                                ),
                              ),
                              title: Row(
                                children: [
                                  Text(
                                    c.authorName,
                                    style: TextStyle(
                                      color: palette.textPrimary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    store.isArabic
                                        ? c.timeAgoAr
                                        : c.timeAgoEn,
                                    style: TextStyle(
                                      color: palette.textSecondary,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  c.text,
                                  style: TextStyle(
                                    color: palette.textPrimary,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                              trailing: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  GestureDetector(
                                    onTap: () => store.toggleCommentLike(
                                        post.id, c.id),
                                    child: Icon(
                                      c.isLiked
                                          ? Icons.favorite_rounded
                                          : Icons.favorite_border_rounded,
                                      size: 18,
                                      color: c.isLiked
                                          ? VioraColors.neonMagenta
                                          : palette.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${c.likesCount}',
                                    style: TextStyle(
                                      color: palette.textSecondary,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.only(
                  left: 14,
                  right: 14,
                  top: 8,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 14,
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundImage: store.currentUser.avatarAsset != null
                          ? AssetImage(store.currentUser.avatarAsset!)
                          : null,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        onSubmitted: (v) => _submitComment(store, v),
                        decoration: InputDecoration(
                          hintText: s.addCommentHint,
                          filled: true,
                          fillColor: palette.elevated,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide(color: palette.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide(color: palette.border),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      decoration: const BoxDecoration(
                        gradient: VioraGradients.primaryPurple,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.send_rounded,
                            color: Colors.white, size: 18),
                        onPressed: () =>
                            _submitComment(store, _controller.text),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
