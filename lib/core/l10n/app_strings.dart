/// Bilingual localization helper (Arabic RTL default & English LTR).
class AppStrings {
  AppStrings(this.isArabic);

  final bool isArabic;

  String t(String ar, String en) => isArabic ? ar : en;

  String get appName => 'Ranya';
  String get appTagline =>
      t('انستغرام الذكاء البنفسجي', 'Purple AI Visual Social');

  // Navigation Tabs
  String get navHome => t('الرئيسية', 'Home');
  String get navExplore => t('استكشاف', 'Explore');
  String get navStudio => t('الذكاء AI', 'AI Studio');
  String get navReels => t('ريلز', 'Reels');
  String get navProfile => t('حسابي', 'Profile');

  // Home Feed
  String get dailyAiBriefTitle =>
      t('موجز Ranya الذكي ✨', 'Ranya AI Daily Brief ✨');
  String get dailyAiBriefSubtitle => t(
        '١٢ إبداعاً بنفسجياً جديداً و٣ ريلز متوافقة مع ذوقك اليوم',
        '12 new amethyst creations & 3 Reels matched to your aesthetic today',
      );
  String get yourStory => t('قصتك', 'Your Story');
  String get aiStoryTag => t('ستوري AI', 'AI Story');
  String get liveBadge => t('مباشر', 'LIVE');

  // Feed Filter Chips
  String get filterAll => t('الكل (منوّع)', 'All (Mixed)');
  String get filterGeneral => t('عام', 'General');
  String get filterComputerScience =>
      t('علوم الحاسوب 💻', 'Computer Science 💻');
  String get filterResearchMethod => t('منهجية البحث 📚', 'Research Method 📚');
  String get filterFollowing => t('المتابَعون', 'Following');
  String get filterFavorites => t('المفضلة', 'Favorites');
  String get filterAiArt => t('إبداعات AI', 'AI Art');
  String get filterPurple => t('طابع بنفسجي', 'Violet Vibes');

  // Post Interactions
  String get follow => t('متابعة', 'Follow');
  String get following => t('متابَع', 'Following');
  String get likesLabel => t('إعجاب', 'likes');
  String get viewAllComments => t('عرض كل التعليقات', 'View all comments');
  String get addCommentHint => t('أضف تعليقاً ذكياً...', 'Add a comment...');
  String get aiTranslate => t('ترجمة / تلخيص AI', 'AI Translate');
  String get aiVision => t('تحليل AI', 'AI Vision');
  String get aiRemix => t('إعادة توليد AI', 'Remix AI');
  String get savedToCollection => t(
      'تم الحفظ في مجموعتك البنفسجية 💜', 'Saved to your Purple Collection 💜');
  String get copiedLink => t('تم نسخ رابط المنشور', 'Post link copied');

  // Explore
  String get exploreTitle => t('اكتشف بالذكاء', 'AI Visual Explore');
  String get exploreHint => t(
        'ابحث عن فكرة، مزاج، لون بنفسجي، أو برومبت...',
        'Search by mood, prompt, creator, or aesthetic...',
      );
  String get trendingAi =>
      t('ترند الذكاء الاصطناعي 🔥', 'Trending AI Picks 🔥');
  String get curatedForYou =>
      t('مختارات ذكية لك ✨', 'Curated For Your Taste ✨');
  String get noResultsTitle =>
      t('لم نعثر على نتائج مطابقة', 'No matching creations found');
  String get noResultsCta => t(
        'ولّد هذه الفكرة الآن في استوديو الذكاء ✨',
        'Generate this idea now in AI Studio ✨',
      );

  // Reels
  String get aiCaptionsOn => t('ترجمة AI فورية', 'AI Live Captions');
  String get aiChapters => t('فصول الريل الذكية', 'AI Smart Chapters');
  String get originalAudio =>
      t('صوت أصلي • إيقاع بنفسجي', 'Original Audio • Violet Synth');

  // AI Studio
  String get studioTitle => t('استوديو Ranya الذكي', 'Ranya AI Studio');
  String get studioSubtitle => t(
        'أنشئ صوراً، ستوريات وريلز بلمسة بنفسجية وذكاء اصطناعي متكامل',
        'Create posts, stories & reels with built-in generative AI',
      );
  String get promptHint => t(
        'صف المشهد أو الفكرة... مثال: مدينة مستقبلية تحت مطر بنفسجي',
        'Describe your scene... e.g. Futuristic amethyst city in neon rain',
      );
  String get generateBtn => t('توليد بالذكاء ✨', 'Generate with AI ✨');
  String get enhancePromptBtn => t('تحسين الوصف', 'Enhance Prompt');
  String get aiCaptionBtn => t('كتابة كابشن AI', 'AI Write Caption');
  String get aiHashtagsBtn => t('وسوم ذكية #', 'Smart Hashtags');
  String get publishBtn => t('نشر الآن في التطبيق 🚀', 'Publish to Feed 🚀');

  // Profile
  String get postsStat => t('منشور', 'Posts');
  String get followersStat => t('متابع', 'Followers');
  String get followingStat => t('يتابع', 'Following');
  String get editProfile => t('تعديل الملف', 'Edit Profile');
  String get shareProfile => t('مشاركة QR', 'Share QR');
  String get aiInsights => t('رؤى AI', 'AI Insights');
  String get tabGrid => t('المنشورات', 'Posts');
  String get tabReels => t('ريلز', 'Reels');
  String get tabAiCreations => t('إبداعات AI', 'AI Art');
  String get tabSaved => t('المحفوظات', 'Saved');

  // DMs & Activity
  String get messagesTitle => t('الرسائل والملاحظات', 'Messages & Notes');
  String get activityTitle => t('النشاط والإشعارات', 'Activity & AI Alerts');
  String get leaveNote => t('ملاحظتك...', 'Your note...');
  String get typeMessageHint =>
      t('اكتب رسالة أو اطلب من AI...', 'Message or ask AI...');

  // Settings
  String get settingsTitle => t('التخصيص والإعدادات', 'Studio & Settings');
  String get darkThemeLabel =>
      t('الوضع الليلي البنفسجي (Amethyst)', 'Midnight Amethyst Dark');
  String get lightThemeLabel =>
      t('وضع اللافندر المضيء (Lavender)', 'Lavender Silk Light');
  String get languageLabel =>
      t('لغة التطبيق (عربي / English)', 'Language (AR / EN)');
  String get aiCopilotLabel => t(
      'تفعيل مساعد الذكاء في التعليقات والمنشورات', 'Enable AI Copilot Assist');
}
