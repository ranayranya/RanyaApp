import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../core/l10n/app_strings.dart';
import '../core/theme/viora_theme.dart';
import '../models/viora_models.dart';
import '../services/device_image_picker.dart';
import '../state/viora_store.dart';
import '../widgets/post_card.dart';
import '../widgets/sliver_helpers.dart';
import '../widgets/viora_artwork.dart';

/// Profile Screen — The Crown Jewel of Sliver Architecture:
/// - NestedScrollView with SliverOverlapAbsorber + SliverOverlapInjector
/// - Expandable, Pinned, Stretchable SliverAppBar (zoom, blur, fadeTitle)
/// - Story Highlights horizontal bar inside SliverToBoxAdapter
/// - Pinned frosted SliverPersistentHeader TabBar (Posts, Reels, AI Art, Saved)
/// - TabBarView with per-tab CustomScrollView + SliverGrid + Saved Collections
/// - Interactive AI Insights Chart Modal, Share QR Nametag Modal, Edit Profile & Settings!
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  void _openPostSheet(BuildContext context, PostItem post) {
    final palette = context.viora;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (ctx, ctrl) => Container(
          decoration: BoxDecoration(
            color: palette.bg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: CustomScrollView(
            controller: ctrl,
            slivers: [
              SliverAppBar(
                pinned: true,
                backgroundColor: palette.bg,
                automaticallyImplyLeading: false,
                title: Text('@${post.author.username}'),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              SliverToBoxAdapter(child: PostCard(post: post)),
            ],
          ),
        ),
      ),
    );
  }

  void _showEditProfileSheet(
      BuildContext context, VioraStore store, AppStrings s) {
    final usernameCtrl = TextEditingController(text: store.currentUser.username);
    final nameAr = TextEditingController(text: store.currentUser.displayNameAr);
    final nameEn = TextEditingController(text: store.currentUser.displayNameEn);
    final bioAr = TextEditingController(text: store.currentUser.bioAr);
    final bioEn = TextEditingController(text: store.currentUser.bioEn);
    final palette = context.viora;

    String? selectedAsset = store.currentUser.avatarAsset;
    Uint8List? selectedBytes = store.currentUser.avatarBytes;
    GenerativeArtStyle? selectedAiStyle = store.currentUser.customAvatarStyle;
    int selectedSeed = store.currentUser.customAvatarSeed;

    const photoOptions = <String>[
      'assets/images/avatar_main.jpg',
      'assets/images/post_cosmic_portrait.jpg',
      'assets/images/post_cs_code.jpg',
      'assets/images/post_research_method.jpg',
      'assets/images/post_ai_crystal.jpg',
      'assets/images/post_cyber_tokyo.jpg',
      'assets/images/post_amethyst_arch.jpg',
      'assets/images/post_lavender_cafe.jpg',
      'assets/images/post_desert_dusk.jpg',
    ];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final previewUser = store.currentUser.copyWith(
            username: usernameCtrl.text.isEmpty ? 'user' : usernameCtrl.text,
            avatarAsset: selectedAsset,
            clearAvatarAsset: selectedAsset == null,
            avatarBytes: selectedBytes,
            clearAvatarBytes: selectedBytes == null,
            customAvatarStyle: selectedAiStyle,
            customAvatarSeed: selectedSeed,
          );

          return Padding(
            padding: EdgeInsets.fromLTRB(
                20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
            child: SingleChildScrollView(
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
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    s.editProfile,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Live Avatar Preview & AI Avatar Button
                  Row(
                    children: [
                      VioraAvatar(user: previewUser, radius: 36),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.t('تغيير الصورة الشخصية', 'Change Profile Photo'),
                              style: TextStyle(
                                color: palette.textPrimary,
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                FilledButton.icon(
                                  key: const Key('pick_device_avatar_btn'),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: VioraColors.royalPurple,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                    minimumSize: Size.zero,
                                  ),
                                  icon: const Icon(Icons.photo_library_outlined,
                                      size: 15),
                                  label: Text(
                                    s.t('من الجهاز 📁', 'From Device 📁'),
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  onPressed: () async {
                                    try {
                                      final picked =
                                          await DeviceImagePickerService
                                              .pickSingleImage();
                                      if (picked != null && ctx.mounted) {
                                        setSheetState(() {
                                          selectedBytes = picked.bytes;
                                          selectedAsset = null;
                                          selectedAiStyle = null;
                                        });
                                      }
                                    } catch (_) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(s.t(
                                                'تعذّر فتح معرض الصور على هذا الجهاز',
                                                'Unable to open image picker')),
                                          ),
                                        );
                                      }
                                    }
                                  },
                                ),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: VioraColors.softOrchid,
                                    side: const BorderSide(
                                        color: VioraColors.electricViolet),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                    minimumSize: Size.zero,
                                  ),
                                  icon:
                                      const Icon(Icons.auto_awesome, size: 15),
                                  label: Text(
                                    s.t('أفاتار AI ✨', 'AI Avatar ✨'),
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  onPressed: () {
                                    final styles = GenerativeArtStyle.values;
                                    final nextIdx = selectedAiStyle == null
                                        ? 0
                                        : (styles.indexOf(selectedAiStyle!) +
                                                1) %
                                            styles.length;
                                    setSheetState(() {
                                      selectedBytes = null;
                                      selectedAsset = null;
                                      selectedAiStyle = styles[nextIdx];
                                      selectedSeed =
                                          DateTime.now().millisecondsSinceEpoch %
                                              10000;
                                    });
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Curated Studio Photo Picker Strip
                  Text(
                    s.t('أو اختر صورة من الاستوديو:', 'Or pick a studio photo:'),
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 64,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: photoOptions.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                      itemBuilder: (_, idx) {
                        final path = photoOptions[idx];
                        final isSelected = selectedAsset == path;
                        return GestureDetector(
                          key: Key('avatar_option_$idx'),
                          onTap: () {
                            setSheetState(() {
                              selectedBytes = null;
                              selectedAsset = path;
                              selectedAiStyle = null;
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.all(2.5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient:
                                  isSelected ? VioraGradients.storyRing : null,
                              border: isSelected
                                  ? null
                                  : Border.all(color: palette.border),
                            ),
                            child: CircleAvatar(
                              radius: 26,
                              backgroundImage: AssetImage(path),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Personal Name
                  TextField(
                    key: const Key('edit_display_name_field'),
                    controller: store.isArabic ? nameAr : nameEn,
                    decoration: InputDecoration(
                      labelText: s.t('الاسم الشخصي', 'Personal Name'),
                      prefixIcon: const Icon(Icons.person_outline_rounded,
                          color: VioraColors.softOrchid),
                      filled: true,
                      fillColor: palette.elevated,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Username Handle
                  TextField(
                    key: const Key('edit_username_field'),
                    controller: usernameCtrl,
                    decoration: InputDecoration(
                      labelText: s.t('اسم المستخدم (@)', 'Username (@handle)'),
                      prefixIcon: const Icon(Icons.alternate_email_rounded,
                          color: VioraColors.softOrchid),
                      filled: true,
                      fillColor: palette.elevated,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Bio
                  TextField(
                    controller: store.isArabic ? bioAr : bioEn,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: s.t('النبذة التعريفية', 'Bio'),
                      filled: true,
                      fillColor: palette.elevated,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton.icon(
                      icon: const Icon(Icons.auto_awesome,
                          color: VioraColors.softOrchid, size: 17),
                      label:
                          Text(s.t('صياغة بايو بالذكاء ✨', 'AI Enhance Bio ✨')),
                      onPressed: () {
                        if (store.isArabic) {
                          bioAr.text =
                              'مصمم عوالم بصرية وتجارب Flutter باللون البنفسجي 💜 | علوم حاسوب & Viora AI ✨';
                        } else {
                          bioEn.text =
                              'Visual architect, CS & Flutter craftsman 💜 | Sculpting radiant Viora AI worlds ✨';
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      key: const Key('save_profile_btn'),
                      style: FilledButton.styleFrom(
                        backgroundColor: VioraColors.royalPurple,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: () {
                        store.updateProfile(
                          username: usernameCtrl.text,
                          displayNameAr: nameAr.text,
                          displayNameEn: nameEn.text,
                          bioAr: bioAr.text,
                          bioEn: bioEn.text,
                          avatarAsset: selectedAsset,
                          clearAvatarAsset: selectedAsset == null,
                          avatarBytes: selectedBytes,
                          clearAvatarBytes: selectedBytes == null,
                          customAvatarStyle: selectedAiStyle,
                          customAvatarSeed: selectedSeed,
                        );
                        Navigator.pop(ctx);
                      },
                      child: Text(s.t('حفظ التغييرات', 'Save Profile')),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showQrShareSheet(BuildContext context, VioraStore store, AppStrings s) {
    final palette = context.viora;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: VioraGradients.primaryPurple,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: VioraColors.electricViolet.withValues(alpha: 0.55),
                blurRadius: 32,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  children: [
                    CustomPaint(
                      size: const Size(160, 160),
                      painter: _PurpleQrPainter(),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '@${store.currentUser.username}',
                      style: const TextStyle(
                        color: VioraColors.deepAmethyst,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                s.t('امسح البطاقة البنفسجية لمتابعتي فوراً 💜',
                    'Scan this Amethyst Card to follow me 💜'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(
                  s.t('إغلاق', 'Close'),
                  style: TextStyle(color: palette.isDark ? Colors.white : Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAiInsightsSheet(
      BuildContext context, VioraStore store, AppStrings s) {
    final palette = context.viora;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.78,
        maxChildSize: 0.94,
        builder: (_, ctrl) => Container(
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: CustomScrollView(
            controller: ctrl,
            slivers: [
              SliverAppBar(
                pinned: true,
                backgroundColor: palette.surface,
                automaticallyImplyLeading: false,
                title: Row(
                  children: [
                    const Icon(Icons.insights_rounded,
                        color: VioraColors.softOrchid),
                    const SizedBox(width: 8),
                    Text(s.t('لوحة تحليلات الذكاء AI',
                        'AI Creator Insights')),
                  ],
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // KPI cards
                      Row(
                        children: [
                          _InsightMetricCard(
                            label: s.t('الوصول الأسبوعي', 'Weekly Reach'),
                            value: '148.2K',
                            delta: '+38%',
                          ),
                          const SizedBox(width: 10),
                          _InsightMetricCard(
                            label: s.t('التفاعل الذكي', 'Engagement'),
                            value: '9.4%',
                            delta: '+14%',
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: palette.elevated,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: palette.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.t('منحنى نمو الوصول (آخر ٧ أيام)',
                                  '7-Day Reach Velocity Curve'),
                              style: TextStyle(
                                color: palette.textPrimary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 14),
                            SizedBox(
                              height: 140,
                              width: double.infinity,
                              child: CustomPaint(
                                painter: _VioletSplineChartPainter(),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      VioraGlassBox(
                        borderRadius: 20,
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            const Icon(Icons.auto_awesome,
                                color: VioraColors.neonMagenta),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                s.t(
                                  'توصية الذكاء: المحتوى ذو الإضاءة البنفسجية + الريلز يحقق أعلى حفظ ومشاركة لدى جمهورك بنسبة 2.4x.',
                                  'AI Tip: Violet neon posts & Reels drive 2.4x higher saves and shares among your audience.',
                                ),
                                style: TextStyle(
                                  color: palette.textPrimary,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSettingsSheet(
      BuildContext context, VioraStore store, AppStrings s) {
    final palette = context.viora;
    final appNameCtrl = TextEditingController(text: store.appName);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            16, 14, 16, MediaQuery.of(ctx).viewInsets.bottom + 26),
        child: SingleChildScrollView(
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
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Center(
                child: Text(
                  s.settingsTitle,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Customize App Name
              Text(
                s.t('اسم التطبيق', 'App Name'),
                style: TextStyle(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('settings_app_name_field'),
                      controller: appNameCtrl,
                      onSubmitted: (val) {
                        store.updateAppName(val);
                        Navigator.pop(ctx);
                      },
                      decoration: InputDecoration(
                        hintText: 'Ranya',
                        prefixIcon: const Icon(Icons.auto_awesome,
                            color: VioraColors.softOrchid, size: 19),
                        filled: true,
                        fillColor: palette.elevated,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: palette.border),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    key: const Key('save_app_name_btn'),
                    style: FilledButton.styleFrom(
                      backgroundColor: VioraColors.royalPurple,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () {
                      store.updateAppName(appNameCtrl.text);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            s.t(
                              'تم تحديث اسم التطبيق إلى "${store.appName}" ✨',
                              'App name updated to "${store.appName}" ✨',
                            ),
                          ),
                        ),
                      );
                      Navigator.pop(ctx);
                    },
                    child: Text(s.t('حفظ', 'Save')),
                  ),
                ],
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: () {
                    appNameCtrl.text = 'Ranya';
                    store.updateAppName('Ranya');
                  },
                  child: Text(
                    s.t('استعادة الاسم الافتراضي (Ranya)', 'Reset to Ranya'),
                    style: const TextStyle(
                      color: VioraColors.softOrchid,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ),
              const Divider(),
              SwitchListTile(
                secondary: const Icon(Icons.dark_mode_rounded,
                    color: VioraColors.softOrchid),
                title: Text(
                    store.isDarkMode ? s.darkThemeLabel : s.lightThemeLabel),
                value: store.isDarkMode,
                activeColor: VioraColors.electricViolet,
                onChanged: (_) => store.toggleThemeMode(),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.translate_rounded,
                    color: VioraColors.softOrchid),
                title: Text(s.languageLabel),
                subtitle:
                    Text(store.isArabic ? 'العربية (RTL)' : 'English (LTR)'),
                value: store.isArabic,
                activeColor: VioraColors.electricViolet,
                onChanged: (_) => store.toggleLocale(),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.auto_awesome,
                    color: VioraColors.neonMagenta),
                title: Text(s.aiCopilotLabel),
                value: store.aiCopilotEnabled,
                activeColor: VioraColors.electricViolet,
                onChanged: (_) => store.toggleAiCopilot(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = VioraScope.of(context);
    final s = AppStrings(store.isArabic);
    final palette = context.viora;
    final user = store.currentUser;

    final allMyPosts = [
      ...store.myPosts,
      ...store.allPosts.where((p) => p.author.id != user.id).take(3),
    ];

    return NestedScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      headerSliverBuilder: (context, innerBoxIsScrolled) => [
        // 1. SliverOverlapAbsorber + Stretchable Expandable SliverAppBar
        SliverOverlapAbsorber(
          handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
          sliver: SliverAppBar(
            pinned: true,
            stretch: true,
            expandedHeight: 392,
            backgroundColor: palette.bg,
            title: AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: innerBoxIsScrolled ? 1.0 : 0.0,
              child: Row(
                children: [
                  Text(
                    '@${user.username}',
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  VioraCreatorBadges(
                    isVerified: user.isVerified,
                    isAiCreator: user.isAiCreator,
                  ),
                ],
              ),
            ),
            actions: [
              IconButton(
                tooltip: s.aiInsights,
                icon: const Icon(Icons.insights_rounded,
                    color: VioraColors.softOrchid),
                onPressed: () => _showAiInsightsSheet(context, store, s),
              ),
              IconButton(
                tooltip: s.settingsTitle,
                icon: Icon(Icons.tune_rounded, color: palette.textPrimary),
                onPressed: () => _showSettingsSheet(context, store, s),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.pin,
              stretchModes: const [
                StretchMode.zoomBackground,
                StretchMode.blurBackground,
              ],
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/images/cover_amethyst.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      decoration: const BoxDecoration(
                          gradient: VioraGradients.primaryPurple),
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          palette.bg.withValues(alpha: 0.2),
                          palette.bg.withValues(alpha: 0.78),
                          palette.bg,
                        ],
                        stops: const [0.0, 0.55, 1.0],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                  SafeArea(
                    child: SingleChildScrollView(
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 48, 16, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              VioraAvatar(user: user, radius: 42),
                              const SizedBox(width: 18),
                              Expanded(
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceAround,
                                  children: [
                                    _StatBlock(
                                      value: '${user.postsCount}',
                                      label: s.postsStat,
                                    ),
                                    _StatBlock(
                                      value: formatCompactCount(
                                        user.followersCount,
                                        isArabic: store.isArabic,
                                      ),
                                      label: s.followersStat,
                                    ),
                                    _StatBlock(
                                      value: '${user.followingCount}',
                                      label: s.followingStat,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        store.isArabic
                                            ? user.displayNameAr
                                            : user.displayNameEn,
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
                              ),
                              const SizedBox(width: 8),
                              VioraAiPill(
                                label: store.isArabic
                                    ? user.aiAuraTagAr
                                    : user.aiAuraTagEn,
                                onTap: () =>
                                    _showAiInsightsSheet(context, store, s),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            store.isArabic ? user.bioAr : user.bioEn,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.textSecondary,
                              fontSize: 13,
                              height: 1.38,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: VioraColors.royalPurple,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  onPressed: () =>
                                      _showEditProfileSheet(context, store, s),
                                  child: Text(s.editProfile,
                                      style: const TextStyle(fontSize: 12.5)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: palette.textPrimary,
                                    side: BorderSide(color: palette.border),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  onPressed: () =>
                                      _showQrShareSheet(context, store, s),
                                  child: Text(s.shareProfile,
                                      style: const TextStyle(fontSize: 12.5)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton.filledTonal(
                                style: IconButton.styleFrom(
                                  backgroundColor: palette.elevated,
                                ),
                                icon: const Icon(Icons.auto_awesome,
                                    color: VioraColors.softOrchid, size: 19),
                                onPressed: () =>
                                    _showAiInsightsSheet(context, store, s),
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

        // 2. Story Highlights Bar
        SliverToBoxAdapter(
          child: SizedBox(
            height: 98,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              scrollDirection: Axis.horizontal,
              itemCount: user.highlights.length,
              separatorBuilder: (_, __) => const SizedBox(width: 14),
              itemBuilder: (context, idx) {
                final h = user.highlights[idx];
                return Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(2.4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: h.gradient),
                      ),
                      child: CircleAvatar(
                        radius: 26,
                        backgroundColor: palette.elevated,
                        backgroundImage: h.imageAsset != null
                            ? AssetImage(h.imageAsset!)
                            : null,
                        child: h.imageAsset == null
                            ? Icon(h.icon, color: Colors.white)
                            : null,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      store.isArabic ? h.titleAr : h.titleEn,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),

        // 3. Pinned Frosted TabBar Header
        SliverPersistentHeader(
          pinned: true,
          delegate: VioraPinnedHeaderDelegate(
            minHeight: 50,
            maxHeight: 50,
            builder: (context, shrinkOffset, overlapsContent) {
              return ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Container(
                    color: palette.bg.withValues(alpha: 0.9),
                    child: TabBar(
                      controller: _tabCtrl,
                      indicatorColor: VioraColors.electricViolet,
                      indicatorWeight: 3,
                      labelColor: VioraColors.softOrchid,
                      unselectedLabelColor: palette.textSecondary,
                      tabs: [
                        Tab(
                          icon: const Icon(Icons.grid_on_rounded, size: 20),
                          text: s.tabGrid,
                          iconMargin: const EdgeInsets.only(bottom: 2),
                        ),
                        Tab(
                          icon: const Icon(Icons.smart_display_outlined,
                              size: 20),
                          text: s.tabReels,
                          iconMargin: const EdgeInsets.only(bottom: 2),
                        ),
                        Tab(
                          icon: const Icon(Icons.auto_awesome, size: 20),
                          text: s.tabAiCreations,
                          iconMargin: const EdgeInsets.only(bottom: 2),
                        ),
                        Tab(
                          icon: const Icon(Icons.bookmark_outline_rounded,
                              size: 20),
                          text: s.tabSaved,
                          iconMargin: const EdgeInsets.only(bottom: 2),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _ProfilePostsGridTab(
            posts: allMyPosts,
            onTapPost: (p) => _openPostSheet(context, p),
          ),
          _ProfileReelsGridTab(reels: store.reels),
          _ProfilePostsGridTab(
            posts: store.myAiPosts,
            showPromptOverlay: true,
            onTapPost: (p) => _openPostSheet(context, p),
          ),
          _ProfilePostsGridTab(
            posts: store.savedPosts,
            onTapPost: (p) => _openPostSheet(context, p),
          ),
        ],
      ),
    );
  }
}

class _ProfilePostsGridTab extends StatelessWidget {
  const _ProfilePostsGridTab({
    required this.posts,
    required this.onTapPost,
    this.showPromptOverlay = false,
  });

  final List<PostItem> posts;
  final ValueChanged<PostItem> onTapPost;
  final bool showPromptOverlay;

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (context) => CustomScrollView(
        slivers: [
          SliverOverlapInjector(
            handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(6, 6, 6, 96),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
                childAspectRatio: 0.92,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, idx) {
                  final post = posts[idx];
                  return GestureDetector(
                    onTap: () => onTapPost(post),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          VioraMediaView(media: post.mediaItems.first),
                          if (post.isAiGenerated)
                            const Positioned(
                              top: 6,
                              left: 6,
                              child: Icon(Icons.auto_awesome,
                                  color: VioraColors.softOrchid, size: 14),
                            ),
                          if (post.mediaItems.length > 1)
                            const Positioned(
                              top: 6,
                              right: 6,
                              child: Icon(Icons.collections_rounded,
                                  color: Colors.white, size: 14),
                            ),
                          if (showPromptOverlay)
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                color: Colors.black54,
                                child: Text(
                                  post.aiModel.split('•').first,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 9.5),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
                childCount: posts.length,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileReelsGridTab extends StatelessWidget {
  const _ProfileReelsGridTab({required this.reels});
  final List<ReelItem> reels;

  @override
  Widget build(BuildContext context) {
    final store = VioraScope.of(context);
    return Builder(
      builder: (context) => CustomScrollView(
        slivers: [
          SliverOverlapInjector(
            handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(6, 6, 6, 96),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
                childAspectRatio: 0.64,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, idx) {
                  final reel = reels[idx % reels.length];
                  return GestureDetector(
                    onTap: () => store.setTab(3),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          VioraMediaView(media: reel.media),
                          Positioned(
                            bottom: 6,
                            left: 6,
                            child: Row(
                              children: [
                                const Icon(Icons.play_arrow_rounded,
                                    color: Colors.white, size: 15),
                                Text(
                                  formatCompactCount(reel.viewsCount),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
                childCount: reels.length,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatBlock extends StatelessWidget {
  const _StatBlock({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.viora;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: TextStyle(
            color: palette.textPrimary,
            fontWeight: FontWeight.w900,
            fontSize: 18,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: palette.textSecondary,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _InsightMetricCard extends StatelessWidget {
  const _InsightMetricCard({
    required this.label,
    required this.value,
    required this.delta,
  });

  final String label;
  final String value;
  final String delta;

  @override
  Widget build(BuildContext context) {
    final palette = context.viora;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: palette.elevated,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: VioraColors.electricViolet.withValues(alpha: 0.35),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(color: palette.textSecondary, fontSize: 12)),
            const SizedBox(height: 6),
            Row(
              children: [
                Text(
                  value,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w900,
                    fontSize: 22,
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: VioraColors.closeFriendsGreen.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    delta,
                    style: const TextStyle(
                      color: VioraColors.closeFriendsGreen,
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _VioletSplineChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final points = [0.68, 0.54, 0.62, 0.38, 0.42, 0.22, 0.14];
    final path = Path();
    final fillPath = Path();

    for (var i = 0; i < points.length; i++) {
      final x = (i / (points.length - 1)) * size.width;
      final y = points[i] * size.height;
      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        final prevX = ((i - 1) / (points.length - 1)) * size.width;
        final prevY = points[i - 1] * size.height;
        final midX = (prevX + x) / 2;
        path.cubicTo(midX, prevY, midX, y, x, y);
        fillPath.cubicTo(midX, prevY, midX, y, x, y);
      }
    }
    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          VioraColors.electricViolet.withValues(alpha: 0.45),
          Colors.transparent,
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Offset.zero & size);
    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..shader = VioraGradients.aiAura.createShader(Offset.zero & size)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, linePaint);

    final dotPaint = Paint()..color = VioraColors.neonMagenta;
    for (var i = 0; i < points.length; i++) {
      final x = (i / (points.length - 1)) * size.width;
      final y = points[i] * size.height;
      canvas.drawCircle(Offset(x, y), 4.2, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PurpleQrPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(2026);
    const grid = 15;
    final cell = size.width / grid;
    final paint = Paint()..color = VioraColors.deepAmethyst;

    for (var r = 0; r < grid; r++) {
      for (var c = 0; c < grid; c++) {
        final isCorner = (r < 4 && c < 4) ||
            (r < 4 && c >= grid - 4) ||
            (r >= grid - 4 && c < 4);
        if (isCorner || rng.nextBool()) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(c * cell + 1, r * cell + 1, cell - 2, cell - 2),
              const Radius.circular(2.5),
            ),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
