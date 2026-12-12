import 'package:flutter/material.dart';
import '../core/l10n/app_strings.dart';
import '../core/theme/viora_theme.dart';
import '../state/viora_store.dart';
import '../widgets/sliver_helpers.dart';
import '../widgets/user_chat_helper.dart';
import '../widgets/viora_artwork.dart';
import 'chat_detail_screen.dart';

/// Direct Messages + Instagram Notes + Viora AI Copilot Companion
/// built with SliverAppBar, SliverPersistentHeader search, SliverToBoxAdapter Notes Tray,
/// and SliverFixedExtentList conversations.
class DirectMessagesScreen extends StatefulWidget {
  const DirectMessagesScreen({super.key});

  @override
  State<DirectMessagesScreen> createState() => _DirectMessagesScreenState();
}

class _DirectMessagesScreenState extends State<DirectMessagesScreen> {
  String _query = '';

  void _openNoteEditor(BuildContext context, VioraStore store, AppStrings s) {
    final ctrl = TextEditingController(
      text: store.isArabic
          ? store.currentUser.noteAr
          : store.currentUser.noteEn,
    );
    final palette = context.viora;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: palette.border),
        ),
        title: Text(s.t('شارك ملاحظة قصيرة (٢٤ ساعة)', 'Share a 24h Note')),
        content: TextField(
          controller: ctrl,
          maxLength: 55,
          decoration: InputDecoration(
            hintText: s.t('بماذا تفكر الآن؟ 💜', 'Share a thought... 💜'),
            filled: true,
            fillColor: palette.elevated,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => ctrl.text = s.t(
              'أصمم عوالم بنفسجية جديدة بـ Viora AI ✨',
              'Crafting luminous violet worlds in AI Studio ✨',
            ),
            child: Text(s.t('اقتراح AI ✨', 'AI Idea ✨')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: VioraColors.royalPurple),
            onPressed: () {
              store.updateMyNote(ctrl.text.trim());
              Navigator.pop(ctx);
            },
            child: Text(s.t('مشاركة', 'Share')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = VioraScope.of(context);
    final s = AppStrings(store.isArabic);
    final palette = context.viora;

    final noteUsers = [store.currentUser, ...store.creators.where((u) => u.noteAr != null)];
    final threads = store.threads.where((t) {
      if (_query.trim().isEmpty) return true;
      return t.peer.username.toLowerCase().contains(_query.toLowerCase()) ||
          t.peer.displayNameAr.contains(_query) ||
          t.peer.displayNameEn.toLowerCase().contains(_query.toLowerCase());
    }).toList();

    final existingPeerIds = store.threads.map((t) => t.peer.id).toSet();
    final otherCreators = store.creators.where((u) {
      if (existingPeerIds.contains(u.id)) return false;
      if (_query.trim().isEmpty) return true;
      return u.username.toLowerCase().contains(_query.toLowerCase()) ||
          u.displayNameAr.contains(_query) ||
          u.displayNameEn.toLowerCase().contains(_query.toLowerCase());
    }).toList();

    return Scaffold(
      backgroundColor: palette.bg,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: palette.bg,
            title: Text(
              s.messagesTitle,
              style: TextStyle(
                color: palette.textPrimary,
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
            actions: [
              IconButton(
                tooltip: s.t('ملاحظة جديدة', 'New Note'),
                icon: const Icon(Icons.edit_note_rounded,
                    color: VioraColors.softOrchid),
                onPressed: () => _openNoteEditor(context, store, s),
              ),
            ],
          ),

          // Pinned Search Header
          SliverPersistentHeader(
            pinned: true,
            delegate: VioraPinnedHeaderDelegate(
              minHeight: 60,
              maxHeight: 60,
              builder: (_, __, ___) => Container(
                color: palette.bg,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: s.t('ابحث في المحادثات...', 'Search chats...'),
                    prefixIcon: const Icon(Icons.search_rounded,
                        color: VioraColors.softOrchid),
                    filled: true,
                    fillColor: palette.elevated,
                    contentPadding: EdgeInsets.zero,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide(color: palette.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide(color: palette.border),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Instagram Notes Horizontal Tray
          SliverToBoxAdapter(
            child: SizedBox(
              height: 132,
              child: ListView.separated(
                key: const Key('notes_tray_list'),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                scrollDirection: Axis.horizontal,
                itemCount: noteUsers.length,
                separatorBuilder: (_, __) => const SizedBox(width: 14),
                itemBuilder: (context, idx) {
                  final u = noteUsers[idx];
                  final isMe = u.id == store.currentUser.id;
                  final note = store.isArabic ? u.noteAr : u.noteEn;
                  return GestureDetector(
                    key: Key('note_user_${u.id}'),
                    onTap: isMe
                        ? () => _openNoteEditor(context, store, s)
                        : () => openChatWithUser(context, u),
                    child: SizedBox(
                      width: 84,
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.bottomCenter,
                        children: [
                          Positioned(
                            bottom: 18,
                            child: VioraAvatar(
                              user: u,
                              radius: 28,
                              showRing: false,
                            ),
                          ),
                          Positioned(
                            top: 0,
                            left: 0,
                            right: 0,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 5),
                              decoration: BoxDecoration(
                                color: palette.elevated,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: VioraColors.softOrchid
                                      .withValues(alpha: 0.4),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        palette.glowColor.withValues(alpha: 0.25),
                                    blurRadius: 10,
                                  ),
                                ],
                              ),
                              child: Text(
                                note ?? s.leaveNote,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: palette.textPrimary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 0,
                            child: Text(
                              isMe ? s.t('ملاحظتك', 'You') : u.username.split('.').first,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: palette.textSecondary,
                                fontSize: 11,
                              ),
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

          // Threads SliverFixedExtentList
          SliverFixedExtentList(
            itemExtent: 82,
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final th = threads[index];
                final lastMsg =
                    th.messages.isNotEmpty ? th.messages.last : null;
                return Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ChatDetailScreen(threadId: th.id),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        gradient: th.isPinnedAi
                            ? LinearGradient(
                                colors: [
                                  VioraColors.royalPurple.withValues(alpha: 0.24),
                                  palette.card,
                                ],
                              )
                            : null,
                        color: th.isPinnedAi ? null : palette.card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: th.isPinnedAi
                              ? VioraColors.electricViolet
                                  .withValues(alpha: 0.55)
                              : palette.border.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Row(
                        children: [
                          Stack(
                            children: [
                              VioraAvatar(
                                  user: th.peer, radius: 25, showRing: th.isPinnedAi),
                              if (th.isOnline)
                                Positioned(
                                  bottom: 1,
                                  right: 1,
                                  child: Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      color: VioraColors.closeFriendsGreen,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                          color: palette.card, width: 2),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        store.isArabic
                                            ? th.peer.displayNameAr
                                            : th.peer.displayNameEn,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: palette.textPrimary,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                    VioraCreatorBadges(
                                      isVerified: th.peer.isVerified,
                                      isAiCreator: th.peer.isAiCreator,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  lastMsg?.text ??
                                      s.t('ابدأ المحادثة الآن 💬',
                                          'Start chatting now 💬'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: th.unreadCount > 0
                                        ? palette.textPrimary
                                        : palette.textSecondary,
                                    fontWeight: th.unreadCount > 0
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                lastMsg?.timeLabel ?? s.t('جديد', 'New'),
                                style: TextStyle(
                                  color: palette.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: 5),
                              if (th.unreadCount > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    gradient: VioraGradients.primaryPurple,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '${th.unreadCount}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
              childCount: threads.length,
            ),
          ),
          if (otherCreators.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                child: Text(
                  s.t('أشخاص يمكنك محادثتهم فوراً 💬',
                      'People you can chat with 💬'),
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            SliverFixedExtentList(
              itemExtent: 74,
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final u = otherCreators[index];
                  return Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => openChatWithUser(context, u),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: palette.elevated,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: palette.border.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Row(
                          children: [
                            VioraAvatar(user: u, radius: 22),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    store.isArabic
                                        ? u.displayNameAr
                                        : u.displayNameEn,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: palette.textPrimary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  Text(
                                    '@${u.username}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: VioraColors.softOrchid,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chat_bubble_outline_rounded,
                                color: VioraColors.softOrchid, size: 19),
                          ],
                        ),
                      ),
                    ),
                  );
                },
                childCount: otherCreators.length,
              ),
            ),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }
}
