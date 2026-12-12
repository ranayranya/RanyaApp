import 'package:flutter/material.dart';
import '../core/l10n/app_strings.dart';
import '../core/theme/viora_theme.dart';
import '../models/viora_models.dart';
import '../screens/chat_detail_screen.dart';
import '../state/viora_store.dart';
import 'sliver_helpers.dart';
import 'viora_artwork.dart';

/// Opens a direct chat thread with any user in the app.
void openChatWithUser(BuildContext context, UserProfile user) {
  final store = VioraScope.of(context);
  if (user.id == store.currentUser.id) {
    store.setTab(4);
    return;
  }
  final thread = store.openOrCreateThread(user);
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ChatDetailScreen(threadId: thread.id),
    ),
  );
}

/// Shows a sleek profile + instant chat sheet when tapping a creator's avatar on posts.
void showUserAvatarSheet(
  BuildContext context,
  UserProfile user, {
  VoidCallback? onWatchStory,
}) {
  final store = VioraScope.of(context);
  if (user.id == store.currentUser.id) {
    store.setTab(4);
    return;
  }
  final s = AppStrings(store.isArabic);
  final palette = context.viora;

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: palette.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: palette.border,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 16),
          VioraAvatar(user: user, radius: 36),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  store.isArabic ? user.displayNameAr : user.displayNameEn,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                  ),
                ),
              ),
              VioraCreatorBadges(
                isVerified: user.isVerified,
                isAiCreator: user.isAiCreator,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '@${user.username} • ${store.isArabic ? user.aiAuraTagAr : user.aiAuraTagEn}',
            style: const TextStyle(
              color: VioraColors.softOrchid,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            store.isArabic ? user.bioAr : user.bioEn,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: palette.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  key: const Key('avatar_sheet_chat_btn'),
                  style: FilledButton.styleFrom(
                    backgroundColor: VioraColors.royalPurple,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                  label: Text(
                    s.t('محادثة الآن 💬', 'Chat Now 💬'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    openChatWithUser(context, user);
                  },
                ),
              ),
              if (onWatchStory != null) ...[
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: VioraColors.softOrchid,
                    side: const BorderSide(color: VioraColors.electricViolet),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.play_circle_outline_rounded, size: 18),
                  label: Text(s.t('القصة', 'Story')),
                  onPressed: () {
                    Navigator.pop(ctx);
                    onWatchStory();
                  },
                ),
              ],
            ],
          ),
        ],
      ),
    ),
  );
}
