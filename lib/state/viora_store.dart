import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/viora_models.dart';

/// Reactive application state + simulated on-device AI engine for Viora AI.
class VioraStore extends ChangeNotifier {
  VioraStore() {
    _seedData();
  }

  // Theme & Localization
  ThemeMode _themeMode = ThemeMode.dark;
  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  bool _isArabic = true;
  bool get isArabic => _isArabic;
  Locale get locale => Locale(_isArabic ? 'ar' : 'en');

  bool _aiCopilotEnabled = true;
  bool get aiCopilotEnabled => _aiCopilotEnabled;

  String _appName = 'Ranya';
  String get appName => _appName;

  bool _preferDeviceStudioMode = false;
  bool get preferDeviceStudioMode => _preferDeviceStudioMode;

  // Navigation
  int _currentTab = 0;
  int get currentTab => _currentTab;

  PostCategory _selectedCategory = PostCategory.all;
  PostCategory get selectedCategory => _selectedCategory;

  // Active User & Creators
  late UserProfile _currentUser;
  UserProfile get currentUser => _currentUser;

  late List<UserProfile> _creators;
  List<UserProfile> get creators => List.unmodifiable(_creators);

  late List<StoryCollection> _stories;
  List<StoryCollection> get stories => List.unmodifiable(_stories);

  late List<PostItem> _posts;
  List<PostItem> get allPosts => List.unmodifiable(_posts);

  late List<ReelItem> _reels;
  List<ReelItem> get reels => List.unmodifiable(_reels);

  late List<ActivityNotification> _activities;
  List<ActivityNotification> get activities => List.unmodifiable(_activities);

  late List<DirectThread> _threads;
  List<DirectThread> get threads => List.unmodifiable(_threads);

  // Track which posts have AI Translation expanded
  final Set<String> _translatedPostIds = {};
  bool isPostTranslated(String postId) => _translatedPostIds.contains(postId);

  // Saved collection filter
  String _selectedSavedCollection = 'الكل';
  String get selectedSavedCollection => _selectedSavedCollection;

  // AI Studio prefill prompt (when user taps "Remix with AI" from a post/explore)
  String _studioDraftPrompt = '';
  String get studioDraftPrompt => _studioDraftPrompt;

  int get unreadActivityCount => _activities.where((a) => a.isUnread).length;
  int get unreadMessagesCount =>
      _threads.fold(0, (sum, t) => sum + t.unreadCount);

  List<PostItem> get filteredFeedPosts {
    switch (_selectedCategory) {
      case PostCategory.all:
        return _posts;
      case PostCategory.general:
        return _posts.where((p) => p.topic == PostTopic.general).toList();
      case PostCategory.computerScience:
        return _posts
            .where((p) => p.topic == PostTopic.computerScience)
            .toList();
      case PostCategory.researchMethod:
        return _posts
            .where((p) => p.topic == PostTopic.researchMethodology)
            .toList();
      case PostCategory.aiArt:
        return _posts
            .where((p) => p.isAiGenerated || p.topic == PostTopic.aiCreativity)
            .toList();
      case PostCategory.following:
        return _posts
            .where(
                (p) => p.author.isFollowing || p.author.id == _currentUser.id)
            .toList();
      case PostCategory.favorites:
        return _posts.where((p) => p.isFavorite || p.isBookmarked).toList();
    }
  }

  List<PostItem> get myPosts =>
      _posts.where((p) => p.author.id == _currentUser.id).toList();

  List<PostItem> get myAiPosts => _posts.where((p) => p.isAiGenerated).toList();

  List<PostItem> get savedPosts => _posts.where((p) => p.isBookmarked).toList();

  void setTab(int index) {
    if (_currentTab == index) return;
    _currentTab = index;
    notifyListeners();
  }

  void setCategory(PostCategory category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void toggleThemeMode() {
    _themeMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }

  void toggleLocale() {
    _isArabic = !_isArabic;
    notifyListeners();
  }

  void toggleAiCopilot() {
    _aiCopilotEnabled = !_aiCopilotEnabled;
    notifyListeners();
  }

  void updateAppName(String name) {
    final trimmed = name.trim();
    _appName = trimmed.isEmpty ? 'Ranya' : trimmed;
    notifyListeners();
  }

  void openComposer({required bool fromDevice}) {
    _preferDeviceStudioMode = fromDevice;
    _currentTab = 2;
    notifyListeners();
  }

  void setStudioDeviceMode(bool fromDevice) {
    if (_preferDeviceStudioMode == fromDevice) return;
    _preferDeviceStudioMode = fromDevice;
    notifyListeners();
  }

  void setSavedCollection(String name) {
    _selectedSavedCollection = name;
    notifyListeners();
  }

  void setStudioRemixPrompt(String prompt) {
    _studioDraftPrompt = prompt;
    _currentTab = 2; // Jump to AI Studio tab
    notifyListeners();
  }

  void togglePostTranslation(String postId) {
    if (_translatedPostIds.contains(postId)) {
      _translatedPostIds.remove(postId);
    } else {
      _translatedPostIds.add(postId);
    }
    notifyListeners();
  }

  void togglePostLike(String postId, {bool forceLike = false}) {
    final idx = _posts.indexWhere((p) => p.id == postId);
    if (idx == -1) return;
    final post = _posts[idx];
    final nextLiked = forceLike ? true : !post.isLiked;
    if (nextLiked == post.isLiked) return;
    _posts[idx] = post.copyWith(
      isLiked: nextLiked,
      likesCount: post.likesCount + (nextLiked ? 1 : -1),
    );
    notifyListeners();
  }

  void togglePostBookmark(String postId, {String? collection}) {
    final idx = _posts.indexWhere((p) => p.id == postId);
    if (idx == -1) return;
    final post = _posts[idx];
    _posts[idx] = post.copyWith(
      isBookmarked: collection != null ? true : !post.isBookmarked,
      savedCollection: collection ?? post.savedCollection,
    );
    notifyListeners();
  }

  void addComment(String postId, String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final idx = _posts.indexWhere((p) => p.id == postId);
    if (idx == -1) return;
    final post = _posts[idx];
    final newComment = CommentItem(
      id: 'c_${DateTime.now().millisecondsSinceEpoch}',
      authorName:
          _isArabic ? _currentUser.displayNameAr : _currentUser.displayNameEn,
      authorHandle: _currentUser.username,
      avatarColors: _currentUser.avatarColors,
      avatarAsset: _currentUser.avatarAsset,
      text: trimmed,
      timeAgoAr: 'الآن',
      timeAgoEn: 'Just now',
      likesCount: 0,
    );
    _posts[idx] = post.copyWith(comments: [newComment, ...post.comments]);
    notifyListeners();
  }

  void toggleCommentLike(String postId, String commentId) {
    final pIdx = _posts.indexWhere((p) => p.id == postId);
    if (pIdx == -1) return;
    final post = _posts[pIdx];
    final updatedComments = post.comments.map((c) {
      if (c.id != commentId) return c;
      final next = !c.isLiked;
      return c.copyWith(
        isLiked: next,
        likesCount: c.likesCount + (next ? 1 : -1),
      );
    }).toList();
    _posts[pIdx] = post.copyWith(comments: updatedComments);
    notifyListeners();
  }

  void toggleFollowUser(String userId) {
    _creators = _creators.map((u) {
      if (u.id != userId) return u;
      final next = !u.isFollowing;
      return u.copyWith(
        isFollowing: next,
        followersCount: u.followersCount + (next ? 1 : -1),
      );
    }).toList();

    _posts = _posts.map((p) {
      if (p.author.id != userId) return p;
      final next = !p.author.isFollowing;
      return p.copyWith(
        author: p.author.copyWith(
          isFollowing: next,
          followersCount: p.author.followersCount + (next ? 1 : -1),
        ),
      );
    }).toList();
    notifyListeners();
  }

  void toggleReelLike(String reelId, {bool forceLike = false}) {
    final idx = _reels.indexWhere((r) => r.id == reelId);
    if (idx == -1) return;
    final reel = _reels[idx];
    final next = forceLike ? true : !reel.isLiked;
    if (next == reel.isLiked) return;
    _reels[idx] = reel.copyWith(
      isLiked: next,
      likesCount: reel.likesCount + (next ? 1 : -1),
    );
    notifyListeners();
  }

  void toggleReelSave(String reelId) {
    final idx = _reels.indexWhere((r) => r.id == reelId);
    if (idx == -1) return;
    final reel = _reels[idx];
    _reels[idx] = reel.copyWith(isSaved: !reel.isSaved);
    notifyListeners();
  }

  void markStoryViewed(String storyId) {
    final idx = _stories.indexWhere((s) => s.id == storyId);
    if (idx == -1) return;
    _stories[idx] = _stories[idx].copyWith(isViewed: true);
    notifyListeners();
  }

  void voteStoryPoll(String storyId, String slideId, int optionIndex) {
    final sIdx = _stories.indexWhere((s) => s.id == storyId);
    if (sIdx == -1) return;
    final collection = _stories[sIdx];
    final updatedSlides = collection.slides.map((slide) {
      if (slide.id != slideId || slide.poll == null) return slide;
      final poll = slide.poll!;
      if (poll.userChoice != null) return slide;
      return slide.copyWith(
        poll: poll.copyWith(
          userChoice: optionIndex,
          votesA: optionIndex == 0 ? poll.votesA + 1 : poll.votesA,
          votesB: optionIndex == 1 ? poll.votesB + 1 : poll.votesB,
        ),
      );
    }).toList();
    _stories[sIdx] = collection.copyWith(slides: updatedSlides);
    notifyListeners();
  }

  void publishAiCreation({
    required String prompt,
    required String captionAr,
    required String captionEn,
    required GenerativeArtStyle style,
    required List<Color> palette,
    required double aspectRatio,
    required List<String> hashtags,
    required bool asStory,
    PostTopic topic = PostTopic.aiCreativity,
    List<MediaContent>? customMediaItems,
    bool isAiGenerated = true,
  }) {
    final seed = prompt.hashCode.abs() % 9999 + 1;
    final primaryMedia =
        (customMediaItems != null && customMediaItems.isNotEmpty)
            ? customMediaItems.first
            : MediaContent(
                generativeStyle: style,
                palette: palette,
                seed: seed,
              );
    final mediaList = (customMediaItems != null && customMediaItems.isNotEmpty)
        ? customMediaItems
        : [primaryMedia];

    if (asStory) {
      final newSlide = StorySlide(
        id: 'slide_${DateTime.now().millisecondsSinceEpoch}',
        media: primaryMedia,
        captionAr: captionAr.isNotEmpty ? captionAr : prompt,
        captionEn: captionEn.isNotEmpty ? captionEn : prompt,
        aiSummaryAr: isAiGenerated
            ? 'ستوري مولّدة باستوديو فيورا الذكي ✨'
            : 'صورة مرفوعة من الجهاز بلمسة فيورا 📷💜',
        aiSummaryEn: isAiGenerated
            ? 'Generated with Viora AI Studio ✨'
            : 'Uploaded from device with Viora grade 📷💜',
        timeAgoAr: 'الآن',
        timeAgoEn: 'Just now',
      );
      final myStoryIdx =
          _stories.indexWhere((s) => s.user.id == _currentUser.id);
      if (myStoryIdx != -1) {
        final existing = _stories[myStoryIdx];
        _stories[myStoryIdx] = existing.copyWith(
          slides: [newSlide, ...existing.slides],
          isViewed: false,
        );
      } else {
        _stories.insert(
          0,
          StoryCollection(
            id: 'story_me',
            user: _currentUser,
            slides: [newSlide],
          ),
        );
      }
    } else {
      final newPost = PostItem(
        id: 'post_${DateTime.now().millisecondsSinceEpoch}',
        author: _currentUser,
        mediaItems: mediaList,
        captionAr: captionAr.isNotEmpty ? captionAr : prompt,
        captionEn: captionEn.isNotEmpty ? captionEn : prompt,
        locationAr:
            isAiGenerated ? 'استوديو فيورا الذكي ✨' : 'من ألبوم الجهاز 📷',
        locationEn: isAiGenerated ? 'Viora AI Studio ✨' : 'Device Gallery 📷',
        timeAgoAr: 'الآن',
        timeAgoEn: 'Just now',
        aiModel: isAiGenerated
            ? 'Viora Diffusion v4 • Amethyst Engine'
            : 'Device Photo + Viora Color Enhance',
        aiPrompt: prompt,
        aiAltTextAr: isAiGenerated
            ? 'عمل فني بصري مولّد بالذكاء الاصطناعي بأسلوب ${style.name} وتدرجات بنفسجية متناغمة.'
            : 'صورة مرفوعة من الجهاز مع تحسينات اللون البنفسجي من فيورا.',
        aiAltTextEn: isAiGenerated
            ? 'AI-generated artwork rendered in ${style.name} style with luminous violet harmony.'
            : 'Uploaded device photo graded with Viora violet aesthetics.',
        aiMoodTagsAr: isAiGenerated
            ? const ['إبداع AI', 'بنفسجي ملكي', 'فن رقمي']
            : const ['من الجهاز', 'عدسة شخصية', 'بنفسجي'],
        aiMoodTagsEn: isAiGenerated
            ? const ['AI Art', 'Royal Violet', 'Digital Vision']
            : const ['Device Photo', 'Personal', 'Violet'],
        aiPalette: palette,
        hashtags: hashtags.isEmpty
            ? ['#VioraAI', '#فن_بنفسجي', '#ذكاء_اصطناعي']
            : hashtags,
        topic: topic,
        aspectRatio: aspectRatio,
        likesCount: 1,
        isLiked: true,
        isAiGenerated: isAiGenerated,
        likedBySample: const ['أنت'],
      );
      _posts.insert(0, newPost);
      _currentUser =
          _currentUser.copyWith(postsCount: _currentUser.postsCount + 1);
    }

    _currentTab = 0; // Navigate to Home feed to showcase published creation
    notifyListeners();
  }

  void updateProfile({
    String? username,
    required String displayNameAr,
    required String displayNameEn,
    required String bioAr,
    required String bioEn,
    String? avatarAsset,
    bool clearAvatarAsset = false,
    Uint8List? avatarBytes,
    bool clearAvatarBytes = false,
    GenerativeArtStyle? customAvatarStyle,
    int? customAvatarSeed,
    List<Color>? avatarColors,
  }) {
    final sanitizedHandle =
        username?.trim().replaceAll('@', '').replaceAll(' ', '_');
    _currentUser = _currentUser.copyWith(
      username: (sanitizedHandle != null && sanitizedHandle.isNotEmpty)
          ? sanitizedHandle
          : null,
      displayNameAr:
          displayNameAr.trim().isNotEmpty ? displayNameAr.trim() : null,
      displayNameEn:
          displayNameEn.trim().isNotEmpty ? displayNameEn.trim() : null,
      bioAr: bioAr,
      bioEn: bioEn,
      avatarAsset: avatarAsset,
      clearAvatarAsset: clearAvatarAsset,
      avatarBytes: avatarBytes,
      clearAvatarBytes: clearAvatarBytes,
      customAvatarStyle: customAvatarStyle,
      customAvatarSeed: customAvatarSeed,
      avatarColors: avatarColors,
    );
    _posts = _posts
        .map((p) => p.author.id == _currentUser.id
            ? p.copyWith(author: _currentUser)
            : p)
        .toList();
    _stories = _stories
        .map((st) => st.user.id == _currentUser.id
            ? StoryCollection(
                id: st.id,
                user: _currentUser,
                slides: st.slides,
                isViewed: st.isViewed,
              )
            : st)
        .toList();
    notifyListeners();
  }

  void updateMyNote(String note) {
    _currentUser = _currentUser.copyWith(
      noteAr: note,
      noteEn: note,
    );
    notifyListeners();
  }

  void markAllActivitiesRead() {
    _activities = _activities.map((a) => a.copyWith(isUnread: false)).toList();
    notifyListeners();
  }

  void acceptFollowRequest(String activityId) {
    _activities = _activities
        .map((a) => a.id == activityId
            ? a.copyWith(isAccepted: true, isUnread: false)
            : a)
        .toList();
    notifyListeners();
  }

  void markThreadRead(String threadId) {
    final idx = _threads.indexWhere((t) => t.id == threadId);
    if (idx == -1) return;
    _threads[idx] = _threads[idx].copyWith(unreadCount: 0);
    notifyListeners();
  }

  DirectThread openOrCreateThread(UserProfile peer) {
    final existingIdx = _threads.indexWhere((t) => t.peer.id == peer.id);
    if (existingIdx != -1) {
      final existing = _threads[existingIdx];
      if (existing.unreadCount > 0) {
        _threads[existingIdx] = existing.copyWith(unreadCount: 0);
        notifyListeners();
      }
      return _threads[existingIdx];
    }

    final newThread = DirectThread(
      id: 'th_${peer.id}',
      peer: peer,
      messages: const [],
      unreadCount: 0,
      isOnline: true,
    );
    final insertIndex = _threads.isNotEmpty && _threads.first.isPinnedAi ? 1 : 0;
    _threads.insert(insertIndex, newThread);
    notifyListeners();
    return newThread;
  }

  UserProfile resolveUserByHandle(
    String handle, {
    String? fallbackName,
    String? fallbackAvatar,
    List<Color>? fallbackColors,
  }) {
    if (handle == _currentUser.username) return _currentUser;
    for (final u in _creators) {
      if (u.username == handle) return u;
    }
    for (final p in _posts) {
      if (p.author.username == handle) return p.author;
    }
    return UserProfile(
      id: 'u_$handle',
      username: handle,
      displayNameAr: fallbackName ?? handle,
      displayNameEn: fallbackName ?? handle,
      bioAr: 'مبدع على Viora AI 💜',
      bioEn: 'Creator on Viora AI 💜',
      aiAuraTagAr: 'هالة: عضو نشط',
      aiAuraTagEn: 'Aura: Active Member',
      avatarColors:
          fallbackColors ?? const [Color(0xFF7C3AED), Color(0xFFC084FC)],
      avatarAsset: fallbackAvatar,
    );
  }

  void sendDirectMessage(
    String threadId,
    String text, {
    String? sharedPostTitle,
    String? sharedPostAsset,
  }) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final idx = _threads.indexWhere((t) => t.id == threadId);
    if (idx == -1) return;
    final thread = _threads[idx];
    final nowLabel = _isArabic ? 'الآن' : 'Now';
    final msg = DirectMessage(
      id: 'm_${DateTime.now().millisecondsSinceEpoch}',
      isFromMe: true,
      text: trimmed,
      timeLabel: nowLabel,
      sharedPostTitle: sharedPostTitle,
      sharedPostAsset: sharedPostAsset,
    );

    final updated = [...thread.messages, msg];
    _threads[idx] = thread.copyWith(messages: updated, unreadCount: 0);
    notifyListeners();

    // If chatting with Viora Copilot AI, generate an intelligent instant reply!
    if (thread.isPinnedAi) {
      Future.delayed(const Duration(milliseconds: 550), () {
        final tIdx = _threads.indexWhere((t) => t.id == threadId);
        if (tIdx == -1) return;
        final current = _threads[tIdx];
        final replyText = _generateCopilotReply(trimmed);
        final aiMsg = DirectMessage(
          id: 'ai_${DateTime.now().millisecondsSinceEpoch}',
          isFromMe: false,
          text: replyText,
          timeLabel: _isArabic ? 'الآن' : 'Now',
        );
        _threads[tIdx] =
            current.copyWith(messages: [...current.messages, aiMsg]);
        notifyListeners();
      });
    }
  }

  void sendVoiceMessage(
    String threadId,
    String durationLabel, {
    String? audioPath,
    List<double> waveformBars = const [],
  }) {
    final idx = _threads.indexWhere((t) => t.id == threadId);
    if (idx == -1) return;
    final thread = _threads[idx];
    final nowLabel = _isArabic ? 'الآن' : 'Now';
    final msg = DirectMessage(
      id: 'v_${DateTime.now().millisecondsSinceEpoch}',
      isFromMe: true,
      isVoiceNote: true,
      voiceDuration: durationLabel,
      voiceAudioPath: audioPath,
      waveformBars: waveformBars,
      text: _isArabic
          ? 'رسالة صوتية ($durationLabel)'
          : 'Voice note ($durationLabel)',
      timeLabel: nowLabel,
    );

    _threads[idx] =
        thread.copyWith(messages: [...thread.messages, msg], unreadCount: 0);
    notifyListeners();

    if (thread.isPinnedAi) {
      Future.delayed(const Duration(milliseconds: 550), () {
        final tIdx = _threads.indexWhere((t) => t.id == threadId);
        if (tIdx == -1) return;
        final current = _threads[tIdx];
        final aiMsg = DirectMessage(
          id: 'ai_v_${DateTime.now().millisecondsSinceEpoch}',
          isFromMe: false,
          text: _isArabic
              ? '🎙️✨ استلمت رسالتك الصوتية ($durationLabel) وحللت نبرتها بنجاح! كيف أساعدك في فكرتك القادمة؟'
              : '🎙️✨ Received your voice note ($durationLabel)! How can I help with your next creative idea?',
          timeLabel: _isArabic ? 'الآن' : 'Now',
        );
        _threads[tIdx] =
            current.copyWith(messages: [...current.messages, aiMsg]);
        notifyListeners();
      });
    }
  }

  void reactToMessage(String threadId, String messageId, String emoji) {
    final idx = _threads.indexWhere((t) => t.id == threadId);
    if (idx == -1) return;
    final thread = _threads[idx];
    final updatedMsgs = thread.messages
        .map((m) => m.id == messageId ? m.copyWith(reaction: emoji) : m)
        .toList();
    _threads[idx] = thread.copyWith(messages: updatedMsgs);
    notifyListeners();
  }

  // Simulated Smart AI Generators
  List<String> generateSmartCommentSuggestions(PostItem post) {
    if (post.topic == PostTopic.computerScience) {
      return _isArabic
          ? [
              'شرح عملي ممتاز لتعقيد الخوارزميات وهيكلة البيانات 💻⚡',
              'تقليل التعقيد الزمني بهذا الأسلوب يرفع كفاءة النظام جداً 🔥',
              'هل تنصح بمراجع إضافية في هياكل البيانات والشبكات؟ 🚀',
            ]
          : [
              'Crystal clear breakdown of algorithm complexity 💻⚡',
              'Clean architecture & O(n log n) optimization rocks 🔥',
              'Any recommended papers on this CS topic? 🚀',
            ];
    }
    if (post.topic == PostTopic.researchMethodology) {
      return _isArabic
          ? [
              'تلخيص منهجي رائع لخطوات البحث العلمي والتوثيق 📚✨',
              'التمييز بين المنهج الكمي والنوعي هنا واضح جداً 💡',
              'هل يفضّل توثيق المراجع بنظام APA أم IEEE في علوم الحاسوب؟ 📖',
            ]
          : [
              'Super helpful breakdown of research methodology steps 📚✨',
              'Clear distinction between quantitative & qualitative design 💡',
              'Do you prefer APA or IEEE citation style for CS papers? 📖',
            ];
    }
    if (_isArabic) {
      return [
        'إبداع خيالي! تدرجات البنفسجي ساحرة 💜✨',
        'الإضاءة والتكوين في هذه اللقطة مذهلة جداً 🔥',
        'ممكن مشاركة إعدادات الـ AI أو الكاميرا؟ 😍',
      ];
    }
    return [
      'Unreal violet palette and lighting! 💜✨',
      'The composition & mood here are next level 🔥',
      'Love the Viora aesthetic — can you share the prompt? 😍',
    ];
  }

  List<String> generateSmartReplyChips(DirectThread thread) {
    if (thread.isPinnedAi) {
      return _isArabic
          ? [
              'اقترح لي فكرة ريل بنفسجي ترند ✨',
              'اكتب لي بايو احترافي لحسابي 💜',
              'حلّل أفضل وقت للنشر اليوم 📊',
            ]
          : [
              'Suggest a trending violet Reel idea ✨',
              'Write a sleek bio for my profile 💜',
              'Analyze best posting time today 📊',
            ];
    }
    return _isArabic
        ? [
            'رهيبة جداً! أعجبتني الفكرة 💜',
            'تم! أرسلها لك بعد قليل ✨',
            'بالتأكيد، لنجربها معاً في استوديو AI 🚀',
          ]
        : [
            'Love this! Looks super clean 💜',
            'Sounds great, sending shortly ✨',
            'Let’s remix it in AI Studio 🚀',
          ];
  }

  String _generateCopilotReply(String userText) {
    final lower = userText.toLowerCase();
    if (_isArabic) {
      if (lower.contains('ريل') ||
          lower.contains('فكرة') ||
          lower.contains('فيديو')) {
        return '✨ فكرة ريل مقترحة لك اليوم:\n"تحوّل مدينة ليلاً إلى عالم أميثيست متوهج" مع انتقال Sliver سريع على إيقاع Synthwave.\n💡 الهاشتاغات: #VioraReels #فن_بنفسجي #ذكاء_اصطناعي\nتريدني أفتحها لك في الاستوديو؟';
      }
      if (lower.contains('بايو') ||
          lower.contains('حساب') ||
          lower.contains('وصف')) {
        return '💜 إليك بايو أنيق لحسابك:\n"مصمم تجارب بصرية & مبدع AI ✨ | أصنع عوالم من البنفسج والضوء 🌌 | Sliver & Flutter Craft"';
      }
      if (lower.contains('وقت') ||
          lower.contains('تفاعل') ||
          lower.contains('نشر')) {
        return '📊 بناءً على تحليل جمهورك: ذروة التفاعل اليوم بين الساعة 8:30 و 10:15 مساءً (+42% وصول متوقع للمحتوى البنفسجي والريلز).';
      }
      return '🤖✨ فكرة رائعة! يمكنني تحويل "$userText" فوراً إلى برومبت احترافي في استوديو AI أو صياغة كابشن جذاب مع وسوم عالية الوصول. جرّب الضغط على تبويب الذكاء AI بالأسفل!';
    }
    return '🤖✨ Great direction! I can turn "$userText" into a luminous violet AI artwork, craft an editorial caption, or forecast peak reach (8:45 PM today looks +42% higher!).';
  }

  String generateEnhancedPrompt(String raw) {
    final base = raw.trim().isEmpty
        ? (_isArabic
            ? 'قصر زجاجي عائم وسط سماء ليل بنفسجية'
            : 'Floating crystal pavilion under a velvet violet sky')
        : raw.trim();
    if (_isArabic) {
      return '$base، إضاءة نيون أرجوانية ناعمة، انعكاسات أميثيست زجاجية، تفاصيل فائقة الدقة 8K، عمق ميدان سينمائي';
    }
    return '$base, soft amethyst rim lighting, liquid glass reflections, hyper-detailed 8K editorial render, volumetric violet mist';
  }

  String generateAiCaption(String prompt, {required int toneIndex}) {
    final topic = prompt.trim().isEmpty
        ? (_isArabic ? 'عالم من البنفسج والخيال' : 'a world of violet light')
        : prompt.trim();
    if (_isArabic) {
      switch (toneIndex) {
        case 0:
          return 'حين يلتقي الخيال بالذكاء الاصطناعي، تولد لحظات لا تُنسى بلون الأرجوان ✨💜\n($topic)';
        case 1:
          return 'تحفة بصرية جديدة صُممت بتناغم لوني مدروس وتفاصيل دقيقة في استوديو Viora AI 🚀🎨';
        default:
          return 'هدوء البنفسج.. حيث يتنفس الإبداع 🌌✨';
      }
    }
    switch (toneIndex) {
      case 0:
        return 'Where imagination meets violet light — crafted in Viora AI Studio ✨💜 ($topic)';
      case 1:
        return 'Next-gen visual storytelling engineered with radiant amethyst precision 🚀🎨';
      default:
        return 'Pure lavender calm in every pixel 🌌✨';
    }
  }

  void _seedData() {
    _currentUser = const UserProfile(
      id: 'me',
      username: 'Rany',
      displayNameAr: 'رانيا',
      displayNameEn: 'Ranya',
      bioAr:
          'أصنع تجارب بصرية وتطبيقات Flutter فائقة الجمال 💜\nاستكشف الفن البنفسجي والذكاء التوليدي ✨',
      bioEn:
          'Crafting luminous Flutter experiences & AI visual worlds 💜\nAmethyst aesthetics • Sliver Architect ✨',
      aiAuraTagAr: 'هالة: مُبتكر نيون بنفسجي ✨',
      aiAuraTagEn: 'Aura: Violet Visionary ✨',
      avatarColors: [Color(0xFF7C3AED), Color(0xFFE879F9)],
      avatarAsset: 'assets/images/post_ai_crystal.jpg',
      isVerified: true,
      isAiCreator: true,
      isFollowing: false,
      followersCount: 28400,
      followingCount: 386,
      postsCount: 42,
      noteAr: 'أجرب Slivers الجديدة مع الذكاء 💜✨',
      noteEn: 'Building magical Slivers with AI 💜✨',
      highlights: [
        StoryHighlight(
          id: 'h1',
          titleAr: 'إبداعات AI',
          titleEn: 'AI Art',
          icon: Icons.auto_awesome,
          gradient: [Color(0xFF7C3AED), Color(0xFFE879F9)],
          imageAsset: 'assets/images/post_ai_crystal.jpg',
        ),
        StoryHighlight(
          id: 'h2',
          titleAr: 'طوكيو ليلاً',
          titleEn: 'Tokyo',
          icon: Icons.nightlife_rounded,
          gradient: [Color(0xFF4F46E5), Color(0xFFA855F7)],
          imageAsset: 'assets/images/post_cyber_tokyo.jpg',
        ),
        StoryHighlight(
          id: 'h3',
          titleAr: 'معمار',
          titleEn: 'Arch',
          icon: Icons.architecture_rounded,
          gradient: [Color(0xFF9333EA), Color(0xFFC084FC)],
          imageAsset: 'assets/images/post_amethyst_arch.jpg',
        ),
        StoryHighlight(
          id: 'h4',
          titleAr: 'قهوة لافندر',
          titleEn: 'Coffee',
          icon: Icons.local_cafe_rounded,
          gradient: [Color(0xFF6D28D9), Color(0xFFEC4899)],
          imageAsset: 'assets/images/post_lavender_cafe.jpg',
        ),
      ],
    );

    const layla = UserProfile(
      id: 'u_layla',
      username: 'layla.visions',
      displayNameAr: 'ليلى العلي',
      displayNameEn: 'Layla Al-Ali',
      bioAr: 'فنانة رقمية متخصصة في الإضاءة البنفسجية والمستقبلية',
      bioEn: 'Digital artist exploring cyberpunk amethyst worlds',
      aiAuraTagAr: 'هالة: حالمة السايبربانك',
      aiAuraTagEn: 'Aura: Cyber Dreamer',
      avatarColors: [Color(0xFFA855F7), Color(0xFFEC4899)],
      avatarAsset: 'assets/images/post_cosmic_portrait.jpg',
      isVerified: true,
      isAiCreator: true,
      isFollowing: true,
      isCloseFriend: true,
      followersCount: 64200,
      followingCount: 210,
      postsCount: 118,
      noteAr: 'برومبت جديد اليوم الساعة ٩ 🌙',
      noteEn: 'Dropping new prompts at 9 PM 🌙',
    );

    const karim = UserProfile(
      id: 'u_karim',
      username: 'karim.arch',
      displayNameAr: 'كريم المعماري',
      displayNameEn: 'Karim Studio',
      bioAr: 'عمارة معاصرة وتصوير الغسق البنفسجي',
      bioEn: 'Contemporary architecture & twilight photography',
      aiAuraTagAr: 'هالة: هندسة الضوء',
      aiAuraTagEn: 'Aura: Light Architect',
      avatarColors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
      avatarAsset: 'assets/images/post_amethyst_arch.jpg',
      isVerified: true,
      isFollowing: true,
      isLive: true,
      followersCount: 41900,
      followingCount: 304,
      postsCount: 84,
      noteAr: 'بث مباشر من الاستوديو 🎥',
      noteEn: 'Live studio walkthrough 🎥',
    );

    const noor = UserProfile(
      id: 'u_noor',
      username: 'noor.lavender',
      displayNameAr: 'نور اللافندر',
      displayNameEn: 'Noor Lavender',
      bioAr: 'تصوير أسلوب حياة • قهوة مختصة وتفاصيل هادئة',
      bioEn: 'Lifestyle, specialty coffee & quiet lavender moments',
      aiAuraTagAr: 'هالة: هدوء اللافندر',
      aiAuraTagEn: 'Aura: Lavender Calm',
      avatarColors: [Color(0xFFC084FC), Color(0xFF7C3AED)],
      avatarAsset: 'assets/images/post_lavender_cafe.jpg',
      isFollowing: true,
      isCloseFriend: true,
      followersCount: 19300,
      followingCount: 512,
      postsCount: 67,
      noteAr: 'أجواء المطر مع قهوة لافندر ☕💜',
      noteEn: 'Rainy mood + lavender latte ☕💜',
    );

    const omar = UserProfile(
      id: 'u_omar',
      username: 'omar.dunes',
      displayNameAr: 'عمر • عدسة الصحراء',
      displayNameEn: 'Omar Dunes',
      bioAr: 'تصوير طبيعة ونجوم الصحراء العربية',
      bioEn: 'Desert twilight & astrophotography',
      aiAuraTagAr: 'هالة: شاعر الغسق',
      aiAuraTagEn: 'Aura: Dusk Poet',
      avatarColors: [Color(0xFF4C1D95), Color(0xFFF472B6)],
      avatarAsset: 'assets/images/post_desert_dusk.jpg',
      isVerified: true,
      isFollowing: false,
      followersCount: 53800,
      followingCount: 145,
      postsCount: 95,
      noteAr: 'الصحراء وقت الشفق غير ✨',
      noteEn: 'Desert twilight hits different ✨',
    );

    const vioraBot = UserProfile(
      id: 'u_viora_bot',
      username: 'viora.copilot',
      displayNameAr: 'مساعد فيورا الذكي 🤖',
      displayNameEn: 'Viora AI Copilot 🤖',
      bioAr: 'مساعدك الشخصي لتوليد الأفكار والكابشن والبرومبتات',
      bioEn: 'Your personal AI creative director & caption assistant',
      aiAuraTagAr: 'نواة الذكاء v4',
      aiAuraTagEn: 'AI Core v4',
      avatarColors: [Color(0xFF6366F1), Color(0xFFE879F9)],
      avatarAsset: 'assets/images/post_ai_crystal.jpg',
      isVerified: true,
      isAiCreator: true,
      isFollowing: true,
      followersCount: 990000,
      followingCount: 1,
      postsCount: 12,
    );

    const drTarek = UserProfile(
      id: 'u_tarek',
      username: 'dr.tarek.cs',
      displayNameAr: 'د. طارق • علوم الحاسوب',
      displayNameEn: 'Dr. Tarek • CS',
      bioAr: 'أستاذ الخوارزميات والذكاء الاصطناعي وهندسة البرمجيات 💻',
      bioEn: 'Algorithms, AI Systems & Software Engineering Educator 💻',
      aiAuraTagAr: 'هالة: خبير الخوارزميات',
      aiAuraTagEn: 'Aura: Algorithm Architect',
      avatarColors: [Color(0xFF4F46E5), Color(0xFF8B5CF6)],
      avatarAsset: 'assets/images/post_cs_code.jpg',
      isVerified: true,
      isAiCreator: true,
      isFollowing: true,
      followersCount: 78400,
      followingCount: 190,
      postsCount: 142,
      noteAr: 'محاضرة اليوم: الأشجار المتوازنة و Graph AI 💻',
      noteEn: 'Today lecture: Balanced Trees & Graph AI 💻',
    );

    const profSalma = UserProfile(
      id: 'u_salma',
      username: 'prof.salma.research',
      displayNameAr: 'د. سلمى • منهجية البحث',
      displayNameEn: 'Dr. Salma • Research',
      bioAr: 'مادة منهجية البحث العلمي، التوثيق الأكاديمي وبناء الفرضيات 📚',
      bioEn: 'Research Methodology, Literature Review & Academic Writing 📚',
      aiAuraTagAr: 'هالة: منهجية علمية',
      aiAuraTagEn: 'Aura: Scholarly Method',
      avatarColors: [Color(0xFF7C3AED), Color(0xFFC084FC)],
      avatarAsset: 'assets/images/post_research_method.jpg',
      isVerified: true,
      isFollowing: true,
      followersCount: 49200,
      followingCount: 120,
      postsCount: 88,
      noteAr: 'كيف نصوغ إشكالية بحث دقيقة؟ 📖✨',
      noteEn: 'How to frame a sharp research problem? 📖✨',
    );

    _creators = [layla, drTarek, profSalma, karim, noor, omar, vioraBot];

    _stories = [
      StoryCollection(
        id: 'st_me',
        user: _currentUser,
        slides: [
          const StorySlide(
            id: 'sl_me_1',
            media: MediaContent(
              assetPath: 'assets/images/cover_amethyst.jpg',
              generativeStyle: GenerativeArtStyle.auroraMesh,
            ),
            captionAr: 'نعمل اليوم على واجهات Sliver بنفسجية مبهرة 💜✨',
            captionEn: 'Crafting silky purple Sliver architectures today 💜✨',
            aiSummaryAr:
                'ملخص AI: استعراض تصميم تطبيق بنفسجي بخصائص Sliver متقدمة.',
            aiSummaryEn: 'AI Summary: Showcasing a purple Sliver UI design.',
            timeAgoAr: 'منذ ساعة',
            timeAgoEn: '1h ago',
            poll: StoryPoll(
              questionAr: 'أي ثيم تفضّلون أكثر؟',
              questionEn: 'Which purple vibe do you prefer?',
              optionAAr: 'بنفسجي ليلي أميثيست 🌌',
              optionAEn: 'Midnight Amethyst 🌌',
              optionBAr: 'لافندر مضيء ناعم 🌸',
              optionBEn: 'Soft Lavender Silk 🌸',
              votesA: 142,
              votesB: 58,
            ),
          ),
        ],
      ),
      StoryCollection(
        id: 'st_layla',
        user: layla,
        slides: [
          const StorySlide(
            id: 'sl_l_1',
            media: MediaContent(
              assetPath: 'assets/images/post_cyber_tokyo.jpg',
              generativeStyle: GenerativeArtStyle.cyberRain,
            ),
            captionAr: 'ليلة ممطرة في طوكيو بلمسة نيون أرجوانية ☔💜',
            captionEn: 'Rainy cyberpunk night in Tokyo with violet neon ☔💜',
            aiSummaryAr:
                'ملخص AI: مشهد ليلي ممطر بألوان النيون البنفسجي والانعكاسات.',
            aiSummaryEn:
                'AI Summary: Rainy neon Tokyo street with violet reflections.',
            timeAgoAr: 'منذ ٢٠ د',
            timeAgoEn: '20m ago',
          ),
          const StorySlide(
            id: 'sl_l_2',
            media: MediaContent(
              assetPath: 'assets/images/post_cosmic_portrait.jpg',
              generativeStyle: GenerativeArtStyle.amethystPortal,
            ),
            captionAr: 'جلسة تصوير بإضاءة Rim Light بنفسجية ✨',
            captionEn: 'Violet rim-light studio portrait session ✨',
            aiSummaryAr: 'ملخص AI: بورتريه فني بإضاءة استوديو بنفسجية درامية.',
            aiSummaryEn:
                'AI Summary: Editorial portrait with dramatic violet rim light.',
            timeAgoAr: 'منذ ١٠ د',
            timeAgoEn: '10m ago',
          ),
        ],
      ),
      StoryCollection(
        id: 'st_karim',
        user: karim,
        slides: [
          const StorySlide(
            id: 'sl_k_1',
            media: MediaContent(
              assetPath: 'assets/images/post_amethyst_arch.jpg',
              generativeStyle: GenerativeArtStyle.amethystPortal,
            ),
            captionAr: 'انعكاس السماء البنفسجية على الماء الصافي 🏛️',
            captionEn:
                'Twilight lavender sky reflecting over calm stone pool 🏛️',
            aiSummaryAr: 'ملخص AI: فناء معماري هادئ يعكس سماء الغسق البنفسجية.',
            aiSummaryEn:
                'AI Summary: Minimalist stone courtyard mirroring violet dusk.',
            timeAgoAr: 'مباشر الآن',
            timeAgoEn: 'LIVE now',
          ),
        ],
      ),
      StoryCollection(
        id: 'st_noor',
        user: noor,
        slides: [
          const StorySlide(
            id: 'sl_n_1',
            media: MediaContent(
              assetPath: 'assets/images/post_lavender_cafe.jpg',
              generativeStyle: GenerativeArtStyle.lavenderWaves,
            ),
            captionAr: 'فنجان لاتيه وسط أزهار اللافندر المجففة ☕💜',
            captionEn: 'Morning latte beside dried lavender stems ☕💜',
            aiSummaryAr: 'ملخص AI: لحظة صباحية هادئة مع قهوة مختصة ولافندر.',
            aiSummaryEn:
                'AI Summary: Cozy artisan coffee & dried lavender aesthetic.',
            timeAgoAr: 'منذ ٣ س',
            timeAgoEn: '3h ago',
          ),
        ],
      ),
      StoryCollection(
        id: 'st_omar',
        user: omar,
        slides: [
          const StorySlide(
            id: 'sl_o_1',
            media: MediaContent(
              assetPath: 'assets/images/post_desert_dusk.jpg',
              generativeStyle: GenerativeArtStyle.neonDunes,
            ),
            captionAr: 'حين تتحول الكثبان الرملية إلى لوحة شفق أرجوانية 🌙',
            captionEn:
                'When desert dunes turn into a twilight violet canvas 🌙',
            aiSummaryAr: 'ملخص AI: منظر طبيعي لكثبان رملية تحت سماء بنفسجية.',
            aiSummaryEn:
                'AI Summary: Arabian desert dunes beneath a purple dusk sky.',
            timeAgoAr: 'منذ ٥ س',
            timeAgoEn: '5h ago',
          ),
        ],
      ),
    ];

    _posts = [
      PostItem(
        id: 'p1',
        author: layla,
        mediaItems: const [
          MediaContent(
            assetPath: 'assets/images/post_cyber_tokyo.jpg',
            generativeStyle: GenerativeArtStyle.cyberRain,
          ),
          MediaContent(
            assetPath: 'assets/images/post_ai_crystal.jpg',
            generativeStyle: GenerativeArtStyle.cosmicCrystal,
          ),
          MediaContent(
            generativeStyle: GenerativeArtStyle.amethystPortal,
            palette: [Color(0xFF3B0764), Color(0xFF9333EA), Color(0xFFF472B6)],
            seed: 91,
          ),
        ],
        captionAr:
            'طوكيو بعد منتصف الليل.. حيث يكتب المطر قصائد من النيون البنفسجي على الإسفلت اللامع ☔💜\nأي لوحة تفضلون من المجموعة؟ (١ أم ٢ أم ٣؟)',
        captionEn:
            'Tokyo past midnight — where rain writes poems of violet neon on wet asphalt ☔💜 Which slide is your favorite (1, 2, or 3)?',
        locationAr: 'شيبويا، طوكيو • عدسة AI',
        locationEn: 'Shibuya, Tokyo • AI Lens',
        timeAgoAr: 'منذ ٣٥ دقيقة',
        timeAgoEn: '35m ago',
        aiModel: 'Viora Vision v4 + Neon Diffusion',
        aiPrompt:
            'Rainy futuristic Tokyo alley bathed in royal purple and neon magenta reflections, 35mm cinematic bokeh',
        aiAltTextAr:
            'زقاق مستقبلي ممطر في طوكيو مضاء بلافتات نيون بنفسجية وأرجوانية تنعكس على الأرضية المبللة.',
        aiAltTextEn:
            'Rain-slicked Tokyo alley illuminated by royal purple and magenta neon reflections.',
        aiMoodTagsAr: const ['سايبربانك', 'مطر ليلي', 'نيون بنفسجي'],
        aiMoodTagsEn: const ['Cyberpunk', 'Night Rain', 'Neon Violet'],
        aiPalette: const [
          Color(0xFF2E1065),
          Color(0xFF8B5CF6),
          Color(0xFFE879F9),
          Color(0xFF38BDF8),
        ],
        hashtags: const ['#طوكيو', '#بنفسجي', '#VioraAI', '#سايبربانك'],
        topic: PostTopic.aiCreativity,
        likesCount: 3420,
        isFavorite: true,
        isAiGenerated: true,
        viewCount: 41200,
        likedBySample: const ['علاء', 'نور', 'كريم'],
        comments: const [
          CommentItem(
            id: 'c1',
            authorName: 'كريم المعماري',
            authorHandle: 'karim.arch',
            avatarColors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
            avatarAsset: 'assets/images/post_amethyst_arch.jpg',
            text:
                'الانعكاسات على الإسفلت خيالية! اللوحة الأولى تفوز بلا منازع 💜🔥',
            timeAgoAr: 'منذ ٢٠ د',
            timeAgoEn: '20m ago',
            likesCount: 48,
          ),
          CommentItem(
            id: 'c2',
            authorName: 'نور اللافندر',
            authorHandle: 'noor.lavender',
            avatarColors: [Color(0xFFC084FC), Color(0xFF7C3AED)],
            avatarAsset: 'assets/images/post_lavender_cafe.jpg',
            text: 'تدرج البنفسجي مع الأزرق السماوي مريح جداً للعين ✨',
            timeAgoAr: 'منذ ١٢ د',
            timeAgoEn: '12m ago',
            likesCount: 19,
          ),
        ],
      ),
      PostItem(
        id: 'p_cs_1',
        author: drTarek,
        mediaItems: const [
          MediaContent(
            assetPath: 'assets/images/post_cs_code.jpg',
            generativeStyle: GenerativeArtStyle.cyberRain,
          ),
          MediaContent(
            generativeStyle: GenerativeArtStyle.amethystPortal,
            palette: [Color(0xFF1E1B4B), Color(0xFF7C3AED), Color(0xFF38BDF8)],
            seed: 404,
          ),
        ],
        captionAr:
            'في علوم الحاسوب 💻⚡: الفرق بين حل برمجي يعمل وحل قابل للتوسع يبدأ من اختيار بنية البيانات (Data Structure) المناسبة!\n• خوارزميات البحث السريع O(log n) في الأشجار المتوازنة\n• الشبكات العصبية وهندسة الانتباه (Attention) في نماذج الذكاء الحديثة.',
        captionEn:
            'In Computer Science 💻⚡: Choosing the right Data Structure turns slow code into scalable engineering! Binary trees O(log n), Graph traversal & Neural Attention mechanisms.',
        locationAr: 'مختبر علوم الحاسوب والذكاء 💻',
        locationEn: 'Computer Science & AI Lab 💻',
        timeAgoAr: 'منذ ساعة',
        timeAgoEn: '1h ago',
        aiModel: 'Viora Code & Graph Vision',
        aiPrompt:
            'Futuristic computer science workstation with glowing purple neural network graph and matrix algorithms',
        aiAltTextAr:
            'محطة عمل لعلوم الحاسوب تعرض مخططات شبكات عصبية وخوارزميات مضاءة باللون البنفسجي.',
        aiAltTextEn:
            'Futuristic computer science workstation displaying violet neural network graphs.',
        aiMoodTagsAr: const ['علوم الحاسوب', 'خوارزميات', 'ذكاء اصطناعي'],
        aiMoodTagsEn: const ['Computer Science', 'Algorithms', 'AI Systems'],
        aiPalette: const [
          Color(0xFF0F172A),
          Color(0xFF6D28D9),
          Color(0xFFA855F7),
          Color(0xFF38BDF8),
        ],
        hashtags: const ['#علوم_الحاسوب', '#خوارزميات', '#هياكل_البيانات'],
        topic: PostTopic.computerScience,
        likesCount: 4890,
        isFavorite: true,
        viewCount: 61400,
        likedBySample: const ['علاء', 'سلمى', 'كريم'],
        comments: const [
          CommentItem(
            id: 'c_cs_1',
            authorName: 'علاء • مصمم AI',
            authorHandle: 'alaa.studio',
            avatarColors: [Color(0xFF7C3AED), Color(0xFFE879F9)],
            avatarAsset: 'assets/images/avatar_main.jpg',
            text:
                'ربط هياكل البيانات مع أداء الواجهات والذكاء يختصر نصف مشاكل الأداء 💻💜',
            timeAgoAr: 'منذ ٣٥ د',
            timeAgoEn: '35m ago',
            likesCount: 31,
          ),
        ],
      ),
      PostItem(
        id: 'p_res_1',
        author: profSalma,
        mediaItems: const [
          MediaContent(
            assetPath: 'assets/images/post_research_method.jpg',
            generativeStyle: GenerativeArtStyle.lavenderWaves,
          ),
          MediaContent(
            generativeStyle: GenerativeArtStyle.auroraMesh,
            palette: [Color(0xFF2E1065), Color(0xFF9333EA), Color(0xFFE9D5FF)],
            seed: 512,
          ),
        ],
        captionAr:
            'خريطة النجاح في مادة منهجية البحث العلمي 📚✨:\n١️⃣ صياغة مشكلة البحث بسؤال واضح وقابل للقياس.\n٢️⃣ مراجعة الأدبيات (Literature Review) وكشف الفجوة البحثية.\n٣️⃣ اختيار المنهج (كمي / نوعي / مختلط) وأدوات جمع البيانات.\n٤️⃣ التوثيق العلمي الدقيق بأسلوب APA أو IEEE وتجنب الانتحال.',
        captionEn:
            'Roadmap to mastering Research Methodology 📚✨: 1) Sharp problem statement, 2) Systematic Literature Review, 3) Quantitative vs Qualitative design, 4) Accurate APA/IEEE citations.',
        locationAr: 'قسم الدراسات والمنهجية 📚',
        locationEn: 'Research Methodology Dept 📚',
        timeAgoAr: 'منذ ساعة ونصف',
        timeAgoEn: '1.5h ago',
        aiModel: 'Viora Academic Mind-Map AI',
        aiPrompt:
            'Academic research methodology desk with hardcover journal, violet glass pen, and study mind map cards',
        aiAltTextAr:
            'مكتب دراسات أكاديمي يحتوي دفتر منهجية البحث العلمي وبطاقات خرائط ذهنية تحت إضاءة بنفسجية.',
        aiAltTextEn:
            'Minimalist academic desk with research methodology journal and purple study lighting.',
        aiMoodTagsAr: const ['منهجية البحث', 'بحث علمي', 'توثيق'],
        aiMoodTagsEn: const ['Research Method', 'Academic', 'Methodology'],
        aiPalette: const [
          Color(0xFF2E1065),
          Color(0xFF7C3AED),
          Color(0xFFC084FC),
          Color(0xFFF3E8FF),
        ],
        hashtags: const ['#منهجية_البحث', '#البحث_العلمي', '#توثيق_APA'],
        topic: PostTopic.researchMethodology,
        likesCount: 3760,
        isBookmarked: true,
        isFavorite: true,
        viewCount: 44800,
        likedBySample: const ['طارق', 'علاء', 'نور'],
        comments: const [
          CommentItem(
            id: 'c_res_1',
            authorName: 'د. طارق • علوم الحاسوب',
            authorHandle: 'dr.tarek.cs',
            avatarColors: [Color(0xFF4F46E5), Color(0xFF8B5CF6)],
            avatarAsset: 'assets/images/post_cs_code.jpg',
            text:
                'كشف الفجوة البحثية هو أهم خطوة قبل كتابة أي رسالة جامعية أو ورقة علمية 👏📚',
            timeAgoAr: 'منذ ٤٥ د',
            timeAgoEn: '45m ago',
            likesCount: 44,
          ),
        ],
      ),
      PostItem(
        id: 'p2',
        author: _currentUser,
        mediaItems: const [
          MediaContent(
            assetPath: 'assets/images/post_ai_crystal.jpg',
            generativeStyle: GenerativeArtStyle.cosmicCrystal,
          ),
          MediaContent(
            assetPath: 'assets/images/cover_amethyst.jpg',
            generativeStyle: GenerativeArtStyle.auroraMesh,
          ),
        ],
        captionAr:
            'نحت بلورة أميثيست رقمية تسبح في فضاء زجاجي ✨💎\nتم التوليد والتنقيح داخل استوديو Viora AI مع استخراج لوحة الألوان تلقائياً.',
        captionEn:
            'Sculpting a floating amethyst crystal in liquid obsidian space ✨💎 Generated & color-graded inside Viora AI Studio.',
        locationAr: 'استوديو فيورا الذكي ✨',
        locationEn: 'Viora AI Studio ✨',
        timeAgoAr: 'منذ ساعتين',
        timeAgoEn: '2h ago',
        aiModel: 'Viora Crystal 3D Engine',
        aiPrompt:
            'Floating iridescent amethyst crystal refracting orchid light beams in obsidian velvet studio, glassmorphism 3D',
        aiAltTextAr:
            'مجسم بلوري ثلاثي الأبعاد باللون البنفسجي اللامع يكسر أشعة الضوء الأرجوانية في استوديو داكن.',
        aiAltTextEn:
            'Iridescent 3D purple crystal sculpture refracting glowing violet light caustics.',
        aiMoodTagsAr: const ['فن ثلاثي الأبعاد', 'كريستال', 'فخامة'],
        aiMoodTagsEn: const ['3D Glass', 'Amethyst', 'Luxury'],
        aiPalette: const [
          Color(0xFF1E0B36),
          Color(0xFF7C3AED),
          Color(0xFFC084FC),
          Color(0xFFF0ABFC),
        ],
        hashtags: const ['#VioraStudio', '#بنفسجي_ملكي', '#فن_رقمي'],
        topic: PostTopic.aiCreativity,
        likesCount: 5180,
        isBookmarked: true,
        isFavorite: true,
        isAiGenerated: true,
        viewCount: 68900,
        likedBySample: const ['ليلى', 'عمر'],
        comments: const [
          CommentItem(
            id: 'c3',
            authorName: 'ليلى العلي',
            authorHandle: 'layla.visions',
            avatarColors: [Color(0xFFA855F7), Color(0xFFEC4899)],
            avatarAsset: 'assets/images/post_cosmic_portrait.jpg',
            text: 'انكسار الضوء داخل الكريستال واقعي بشكل مذهل 💎💜',
            timeAgoAr: 'منذ ساعة',
            timeAgoEn: '1h ago',
            likesCount: 74,
          ),
        ],
      ),
      PostItem(
        id: 'p_cs_2',
        author: _currentUser,
        mediaItems: const [
          MediaContent(
            generativeStyle: GenerativeArtStyle.cosmicCrystal,
            palette: [Color(0xFF1E0B36), Color(0xFF6366F1), Color(0xFFC084FC)],
            seed: 808,
          ),
        ],
        captionAr:
            'في هندسة البرمجيات وتطبيقات Flutter 🚀💻: استخدام Slivers (مثل SliverPersistentHeader و SliverMainAxisGroup و NestedScrollView) يمنحنا تمرير كسول O(1) للذاكرة وسلاسة عالية على كل الأجهزة!',
        captionEn:
            'Software Engineering & Flutter 🚀💻: Leveraging Slivers gives lazy viewport rendering and silky 120fps scrolling across mobile and desktop!',
        locationAr: 'مختبر هندسة البرمجيات 💻',
        locationEn: 'Software Engineering Lab 💻',
        timeAgoAr: 'منذ ٣ ساعات',
        timeAgoEn: '3h ago',
        aiModel: 'Viora Architecture Analyzer',
        aiPrompt:
            '3D glassmorphic software architecture layers glowing in indigo and violet light',
        aiAltTextAr:
            'رسم مفاهيمي لطبقات معمارية البرمجيات وهندسة الواجهات بألوان النيلي والبنفسجي.',
        aiAltTextEn:
            'Conceptual 3D visualization of layered software architecture in violet.',
        aiMoodTagsAr: const ['علوم الحاسوب', 'هندسة برمجيات', 'فلاتر'],
        aiMoodTagsEn: const ['Computer Science', 'Clean Code', 'Flutter'],
        aiPalette: const [
          Color(0xFF1E0B36),
          Color(0xFF6366F1),
          Color(0xFFC084FC),
          Color(0xFFE879F9),
        ],
        hashtags: const ['#علوم_الحاسوب', '#Flutter', '#هندسة_البرمجيات'],
        topic: PostTopic.computerScience,
        likesCount: 2940,
        viewCount: 33200,
        likedBySample: const ['طارق', 'ليلى'],
      ),
      PostItem(
        id: 'p_res_2',
        author: profSalma,
        mediaItems: const [
          MediaContent(
            generativeStyle: GenerativeArtStyle.amethystPortal,
            palette: [Color(0xFF3B0764), Color(0xFF8B5CF6), Color(0xFFF5D0FE)],
            seed: 909,
          ),
        ],
        captionAr:
            'سؤال مهم في منهجية البحث العلمي 🔎📖:\nمتى نختار المنهج الكمي (استبانات وإحصاء رقمي) ومتى نختار المنهج النوعي (مقابلات وتحليل مضمون)؟\nالقاعدة الذهبية: المنهج يحدده سؤال البحث نفسه وليس تفضيل الباحث!',
        captionEn:
            'Key rule in Research Methodology 🔎📖: Choose Quantitative for measurable variables & hypotheses, Qualitative for deep human/contextual meaning — let your research question decide!',
        locationAr: 'ندوة منهجية البحث العلمي 📚',
        locationEn: 'Methodology Seminar 📚',
        timeAgoAr: 'منذ ٥ ساعات',
        timeAgoEn: '5h ago',
        aiModel: 'Viora Research Companion',
        aiPrompt:
            'Abstract purple glowing concentric rings symbolizing quantitative and qualitative research synthesis',
        aiAltTextAr:
            'دوائر متداخلة بنفسجية تمثل تكامل المنهج الكمي والنوعي في البحث العلمي.',
        aiAltTextEn:
            'Concentric violet rings representing quantitative and qualitative research design.',
        aiMoodTagsAr: const ['منهجية البحث', 'منهج كمي', 'منهج نوعي'],
        aiMoodTagsEn: const ['Research Method', 'Quantitative', 'Qualitative'],
        aiPalette: const [
          Color(0xFF3B0764),
          Color(0xFF8B5CF6),
          Color(0xFFD8B4FE),
          Color(0xFFF5D0FE),
        ],
        hashtags: const ['#منهجية_البحث', '#تحليل_بيانات', '#رسائل_علمية'],
        topic: PostTopic.researchMethodology,
        likesCount: 2410,
        viewCount: 27900,
        likedBySample: const ['علاء', 'سلمى'],
      ),
      PostItem(
        id: 'p3',
        author: karim,
        mediaItems: const [
          MediaContent(
            assetPath: 'assets/images/post_amethyst_arch.jpg',
            generativeStyle: GenerativeArtStyle.amethystPortal,
          ),
        ],
        captionAr:
            'هندسة السكون.. فناء حجري منحني يعانق سماء الشفق البنفسجية فوق مرآة الماء 🏛️🌌',
        captionEn:
            'Architecture of stillness — curved travertine walls embracing a lavender twilight sky over still water 🏛️🌌',
        locationAr: 'الدرعية، الرياض',
        locationEn: 'Diriyah, Riyadh',
        timeAgoAr: 'منذ ٤ ساعات',
        timeAgoEn: '4h ago',
        aiModel: 'Natural Lens + AI Dusk Enhance',
        aiPrompt:
            'Minimalist curved stone architectural courtyard with reflecting pool and twilight lavender sky',
        aiAltTextAr:
            'تصميم معماري حديث بجدران حجرية منحنية وحوض مائي هادئ يعكس ألوان الغسق البنفسجي.',
        aiAltTextEn:
            'Minimalist curved architectural courtyard mirroring a twilight lavender sky.',
        aiMoodTagsAr: const ['عمارة', 'هدوء', 'شفق'],
        aiMoodTagsEn: const ['Architecture', 'Serenity', 'Twilight'],
        aiPalette: const [
          Color(0xFF312E81),
          Color(0xFF7C3AED),
          Color(0xFFD8B4FE),
          Color(0xFFE5D4C0),
        ],
        hashtags: const ['#عمارة', '#تصوير', '#بنفسجي'],
        likesCount: 2890,
        isFavorite: true,
        viewCount: 29500,
        likedBySample: const ['نور', 'علاء'],
      ),
      PostItem(
        id: 'p4',
        author: noor,
        mediaItems: const [
          MediaContent(
            assetPath: 'assets/images/post_lavender_cafe.jpg',
            generativeStyle: GenerativeArtStyle.lavenderWaves,
          ),
        ],
        captionAr:
            'تفاصيل الصباح الهادئ: لاتيه دافئ بجانب أزهار اللافندر وإضاءة الغروب البنفسجية ☕🪻💜',
        captionEn:
            'Quiet morning rituals: artisan latte beside dried lavender stems in soft violet window light ☕🪻💜',
        locationAr: 'حي الجميرا، دبي',
        locationEn: 'Jumeirah, Dubai',
        timeAgoAr: 'منذ ٦ ساعات',
        timeAgoEn: '6h ago',
        aiModel: 'Viora Film Color AI',
        aiPrompt:
            'Artisan latte art beside glass vase of dried purple lavender on dark marble table',
        aiAltTextAr:
            'كوب قهوة مختصة بجانب مزهرية زجاجية تحوي أغصان لافندر بنفسجية على رخام داكن.',
        aiAltTextEn:
            'Specialty latte art beside dried lavender stems on veined dark marble.',
        aiMoodTagsAr: const ['قهوة', 'لافندر', 'أسلوب حياة'],
        aiMoodTagsEn: const ['Coffee', 'Lavender', 'Lifestyle'],
        aiPalette: const [
          Color(0xFF2E1B4B),
          Color(0xFF9333EA),
          Color(0xFFD8B4FE),
          Color(0xFFDDD6FE),
        ],
        hashtags: const ['#قهوة_مختصة', '#لافندر', '#جمال'],
        likesCount: 1940,
        isBookmarked: true,
        viewCount: 21000,
        likedBySample: const ['ليلى', 'عمر'],
      ),
      PostItem(
        id: 'p5',
        author: layla,
        mediaItems: const [
          MediaContent(
            assetPath: 'assets/images/post_cosmic_portrait.jpg',
            generativeStyle: GenerativeArtStyle.amethystPortal,
          ),
        ],
        captionAr:
            'إضاءة الاستوديو لا تحتاج سوى شعاع أميثيست وظلّ عميق لتحكي قصة كاملة 💜📸',
        captionEn:
            'All a portrait needs is a single amethyst rim light and deep velvet shadows 💜📸',
        locationAr: 'استوديو الضوء، بيروت',
        locationEn: 'Light Studio, Beirut',
        timeAgoAr: 'منذ ٩ ساعات',
        timeAgoEn: '9h ago',
        aiModel: 'Viora Portrait Rim AI',
        aiPrompt:
            'Editorial fashion portrait illuminated by violet and orchid neon rim light on deep purple backdrop',
        aiAltTextAr:
            'بورتريه أزياء فني بإضاءة حافة بنفسجية متوهجة أمام خلفية داكنة.',
        aiAltTextEn:
            'Editorial portrait sculpted by luminous violet and orchid rim lighting.',
        aiMoodTagsAr: const ['بورتريه', 'أزياء', 'إضاءة نيون'],
        aiMoodTagsEn: const ['Portrait', 'Editorial', 'Rim Light'],
        aiPalette: const [
          Color(0xFF140729),
          Color(0xFF7E22CE),
          Color(0xFFE879F9),
          Color(0xFFF5D0FE),
        ],
        hashtags: const ['#بورتريه', '#إضاءة', '#بنفسجي'],
        topic: PostTopic.aiCreativity,
        aspectRatio: 0.85,
        likesCount: 4120,
        isAiGenerated: true,
        viewCount: 51300,
        likedBySample: const ['علاء', 'كريم'],
      ),
      PostItem(
        id: 'p6',
        author: omar,
        mediaItems: const [
          MediaContent(
            assetPath: 'assets/images/post_desert_dusk.jpg',
            generativeStyle: GenerativeArtStyle.neonDunes,
          ),
        ],
        captionAr:
            'الصحراء العربية عند ساعة الشفق البنفسجي.. سكون يمتد إلى ما لا نهاية 🌙🏜️',
        captionEn:
            'The Arabian dunes during the violet twilight hour — infinite serenity 🌙🏜️',
        locationAr: 'العلا، المملكة العربية السعودية',
        locationEn: 'AlUla, Saudi Arabia',
        timeAgoAr: 'منذ يوم',
        timeAgoEn: '1d ago',
        aiModel: 'Astrophotography + AI Noise Clean',
        aiPrompt:
            'Sweeping Arabian desert sand dunes under purple and rose twilight sky with faint stars',
        aiAltTextAr:
            'كثبان رملية متموجة وقت الغسق تحت سماء متدرجة من البنفسجي إلى النيلي مع أولى النجوم.',
        aiAltTextEn:
            'Wind-rippled desert sand dunes beneath a purple and indigo twilight sky.',
        aiMoodTagsAr: const ['العلا', 'شفق', 'طبيعة'],
        aiMoodTagsEn: const ['AlUla', 'Dusk', 'Nature'],
        aiPalette: const [
          Color(0xFF1E1B4B),
          Color(0xFF6D28D9),
          Color(0xFFC084FC),
          Color(0xFFF9A8D4),
        ],
        hashtags: const ['#العلا', '#صحراء', '#شفق_بنفسجي'],
        likesCount: 6250,
        isBookmarked: true,
        viewCount: 84200,
        likedBySample: const ['كريم', 'علاء', 'نور'],
      ),
    ];

    _reels = [
      ReelItem(
        id: 'r1',
        author: layla,
        titleAr: 'رحلة نيون طوكيو في ١٥ ثانية',
        titleEn: 'Neon Tokyo Rain Journey',
        captionAr:
            'كيف تحول صورة عادية إلى مشهد سينمائي بنفسجي باستخدام Viora AI ✨☔',
        captionEn:
            'Turning rainy street shots into violet cinema using Viora AI ✨☔',
        audioTitle: 'Amethyst Midnight • Synthwave AI Mix',
        aiCaptionsAr: const [
          'ابدأ بلقطة شوارع ممطرة مع إضاءة منخفضة...',
          'فعّل فلتر النيون الأرجواني بنسبة ٦٨٪',
          'النتيجة: عمق بصري وانعكاسات ساحرة 💜',
        ],
        aiCaptionsEn: const [
          'Start with a low-light rainy street frame...',
          'Apply Royal Violet Neon grading at 68%',
          'Result: luminous reflections & cinematic depth 💜',
        ],
        aiChaptersAr: const [
          'اللقطة الأصلية',
          'تدرج البنفسجي',
          'النتيجة النهائية'
        ],
        aiChaptersEn: const ['Raw Frame', 'Violet Grade', 'Final Render'],
        media: const MediaContent(
          assetPath: 'assets/images/post_cyber_tokyo.jpg',
          generativeStyle: GenerativeArtStyle.cyberRain,
          palette: [Color(0xFF1E0B36), Color(0xFF8B5CF6), Color(0xFFE879F9)],
          seed: 101,
        ),
        likesCount: 18400,
        commentsCount: 540,
        sharesCount: 912,
        viewsCount: 245000,
      ),
      ReelItem(
        id: 'r2',
        author: _currentUser,
        titleAr: 'توليد بلورات الأميثيست ثلاثية الأبعاد',
        titleEn: '3D Amethyst Crystal Diffusion',
        captionAr:
            'شاهد كيف ينسج الذكاء الاصطناعي موجات الكريستال البنفسجي حيّاً أمامك 💎✨',
        captionEn:
            'Watch generative AI sculpt iridescent amethyst waves in real time 💎✨',
        audioTitle: 'Crystal Resonance • Viora SoundLab',
        aiCaptionsAr: const [
          'تشكيل النواة البلورية بالإضاءة المحيطية...',
          'إضافة انكسارات الأوركيد وتوهج الأثير',
          'جاهز للنشر بجودة فائقة 🚀',
        ],
        aiCaptionsEn: const [
          'Sculpting the crystalline core with rim glow...',
          'Adding orchid refraction & ether shimmer',
          'Ready for 8K social showcase 🚀',
        ],
        aiChaptersAr: const ['الهندسة', 'انكسار الضوء', 'التصدير'],
        aiChaptersEn: const ['Geometry', 'Refraction', 'Export'],
        media: const MediaContent(
          assetPath: 'assets/images/post_ai_crystal.jpg',
          generativeStyle: GenerativeArtStyle.cosmicCrystal,
          palette: [Color(0xFF0F0524), Color(0xFF7C3AED), Color(0xFFF0ABFC)],
          seed: 202,
        ),
        likesCount: 24900,
        commentsCount: 830,
        sharesCount: 1420,
        viewsCount: 380000,
        isLiked: true,
      ),
      ReelItem(
        id: 'r3',
        author: omar,
        titleAr: 'شفق العلا البنفسجي • تايم لابس',
        titleEn: 'AlUla Violet Dusk Timelapse',
        captionAr:
            'لحظة تحوّل السماء فوق الكثبان إلى بحر من اللافندر والنجوم 🌌🏜️',
        captionEn:
            'Watching the desert sky melt into velvet lavender and starlight 🌌🏜️',
        audioTitle: 'Desert Stardust • Ambient Oud & Pad',
        aiCaptionsAr: const [
          'غروب الشمس فوق رمال العلا الذهبية',
          'تلاقي الأرجوان والنيلي في الأفق',
          'ظهور النجوم الأولى في سماء صافية ✨',
        ],
        aiCaptionsEn: const [
          'Sunset fading over AlUla golden dunes',
          'Violet & indigo meeting at the horizon',
          'First stars emerging across clear skies ✨',
        ],
        aiChaptersAr: const ['الغروب', 'الساعة الزرقاء', 'النجوم'],
        aiChaptersEn: const ['Sunset', 'Blue Hour', 'Starlight'],
        media: const MediaContent(
          assetPath: 'assets/images/post_desert_dusk.jpg',
          generativeStyle: GenerativeArtStyle.neonDunes,
          palette: [Color(0xFF170B3B), Color(0xFF9333EA), Color(0xFFF472B6)],
          seed: 303,
        ),
        likesCount: 31200,
        commentsCount: 690,
        sharesCount: 1850,
        viewsCount: 412000,
      ),
    ];

    _activities = [
      ActivityNotification(
        id: 'act1',
        user: layla,
        group: ActivityGroup.today,
        type: ActivityType.like,
        messageAr: 'أعجبت بمنشورك "بلورة أميثيست رقمية" وكتبت تعليقاً 💜',
        messageEn: 'liked your "3D Amethyst Crystal" post & commented 💜',
        timeAgoAr: 'منذ ٨ د',
        timeAgoEn: '8m ago',
        thumbnailAsset: 'assets/images/post_ai_crystal.jpg',
        isUnread: true,
      ),
      ActivityNotification(
        id: 'act2',
        user: vioraBot,
        group: ActivityGroup.today,
        type: ActivityType.aiDigest,
        messageAr:
            'تقرير الذكاء: منشوراتك حققت +٣٨٪ وصولاً إضافياً هذا الأسبوع! 📈',
        messageEn:
            'AI Digest: Your posts achieved +38% extra reach this week! 📈',
        timeAgoAr: 'منذ ٢٥ د',
        timeAgoEn: '25m ago',
        thumbnailAsset: 'assets/images/cover_amethyst.jpg',
        isUnread: true,
      ),
      ActivityNotification(
        id: 'act3',
        user: omar,
        group: ActivityGroup.today,
        type: ActivityType.followRequest,
        messageAr: 'أرسل لك طلب متابعة ويتابع أعمالك بالذكاء الاصطناعي',
        messageEn: 'requested to follow you and your AI creations',
        timeAgoAr: 'منذ ساعة',
        timeAgoEn: '1h ago',
        isUnread: true,
      ),
      ActivityNotification(
        id: 'act4',
        user: karim,
        group: ActivityGroup.thisWeek,
        type: ActivityType.mention,
        messageAr: 'أشار إليك في ستوري: "إلهام معماري بأسلوب @alaa.studio" 🏛️',
        messageEn: 'mentioned you in a story: "Inspired by @alaa.studio" 🏛️',
        timeAgoAr: 'منذ يومين',
        timeAgoEn: '2d ago',
        thumbnailAsset: 'assets/images/post_amethyst_arch.jpg',
      ),
      ActivityNotification(
        id: 'act5',
        user: noor,
        group: ActivityGroup.thisWeek,
        type: ActivityType.comment,
        messageAr: 'علّقت: "تدرج الألوان البنفسجية مذهل!" ✨',
        messageEn: 'commented: "Love the royal violet gradient!" ✨',
        timeAgoAr: 'منذ ٣ أيام',
        timeAgoEn: '3d ago',
        thumbnailAsset: 'assets/images/post_lavender_cafe.jpg',
      ),
      ActivityNotification(
        id: 'act6',
        user: omar,
        group: ActivityGroup.suggestions,
        type: ActivityType.follow,
        messageAr:
            'مقترح بالذكاء الاصطناعي: يتشارك معك حب التصوير الليلي البنفسجي',
        messageEn:
            'AI Suggested: Shares your love for violet twilight photography',
        timeAgoAr: 'مقترح',
        timeAgoEn: 'Suggested',
      ),
    ];

    _threads = [
      DirectThread(
        id: 'th_copilot',
        peer: vioraBot,
        isPinnedAi: true,
        unreadCount: 1,
        messages: const [
          DirectMessage(
            id: 'm_ai_1',
            isFromMe: false,
            text:
                'أهلاً علاء! 🤖💜 أنا مساعد Viora الذكي. أستطيع توليد أفكار ريلز، تحسين برومبتات الصور، أو تحليل أفضل وقت للنشر.',
            timeLabel: '02:15 PM',
          ),
        ],
      ),
      DirectThread(
        id: 'th_layla',
        peer: layla,
        unreadCount: 2,
        messages: const [
          DirectMessage(
            id: 'm_l_1',
            isFromMe: false,
            text:
                'أهلاً! شفت تصميم الكريستال البنفسجي الجديد، الإضاءة خرافيّة ✨',
            timeLabel: '01:40 PM',
            reaction: '💜',
          ),
          DirectMessage(
            id: 'm_l_2',
            isFromMe: true,
            text: 'شكراً ليلى! جرّبت دمج Viora Diffusion مع طبقة زجاجية ✨',
            timeLabel: '01:42 PM',
          ),
          DirectMessage(
            id: 'm_l_3',
            isFromMe: false,
            text: 'شاركت معك لقطة طوكيو الجديدة، شرايك نسوي ريمكس مشترك؟ ☔',
            timeLabel: '01:45 PM',
            sharedPostTitle: 'طوكيو بعد منتصف الليل 💜',
            sharedPostAsset: 'assets/images/post_cyber_tokyo.jpg',
          ),
        ],
      ),
      DirectThread(
        id: 'th_karim',
        peer: karim,
        unreadCount: 0,
        messages: const [
          DirectMessage(
            id: 'm_k_1',
            isFromMe: false,
            isVoiceNote: true,
            voiceDuration: '0:24',
            text: 'رسالة صوتية',
            timeLabel: 'أمس',
          ),
          DirectMessage(
            id: 'm_k_2',
            isFromMe: true,
            text: 'رائع جداً يا كريم! موعدنا في الاستوديو المساء 🏛️✨',
            timeLabel: 'أمس',
          ),
        ],
      ),
      DirectThread(
        id: 'th_noor',
        peer: noor,
        unreadCount: 0,
        messages: const [
          DirectMessage(
            id: 'm_n_1',
            isFromMe: false,
            text: 'قهوة اللافندر اليوم كانت مثالية للتصوير ☕💜',
            timeLabel: 'منذ يومين',
          ),
        ],
      ),
    ];
  }
}

/// InheritedNotifier to expose VioraStore cleanly across the widget tree.
class VioraScope extends InheritedNotifier<VioraStore> {
  const VioraScope({
    super.key,
    required VioraStore store,
    required super.child,
  }) : super(notifier: store);

  static VioraStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<VioraScope>();
    assert(scope != null, 'VioraScope not found in widget tree');
    return scope!.notifier!;
  }
}
