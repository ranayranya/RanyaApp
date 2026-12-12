import 'package:flutter/material.dart';
import '../core/l10n/app_strings.dart';
import '../core/theme/viora_theme.dart';
import '../models/viora_models.dart';
import '../services/device_image_picker.dart';
import '../state/viora_store.dart';
import '../widgets/viora_artwork.dart';

/// Viora AI Studio & Media Composer built with Slivers:
/// - SliverAppBar with purple creative studio gradient
/// - SliverToBoxAdapter live preview canvas with progressive AI diffusion animation
/// - SliverPadding + SliverGrid for style presets
/// - AI Prompt Enhancer, AI Caption Writer, Smart Hashtags, Filter Grading & Publish!
class AiStudioScreen extends StatefulWidget {
  const AiStudioScreen({super.key});

  @override
  State<AiStudioScreen> createState() => _AiStudioScreenState();
}

class _AiStudioScreenState extends State<AiStudioScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _promptCtrl = TextEditingController();
  final TextEditingController _captionCtrl = TextEditingController();
  late final AnimationController _genCtrl;

  GenerativeArtStyle _selectedStyle = GenerativeArtStyle.cosmicCrystal;
  int _selectedPaletteIdx = 0;
  double _aspectRatio = 1.0;
  bool _publishAsStory = false;
  bool _isGenerating = false;
  double _purpleTint = 0.14;
  int _seed = 77;
  int _captionTone = 0;
  PostTopic _selectedTopic = PostTopic.aiCreativity;
  final List<PickedDeviceImage> _deviceImages = [];
  int _activeDeviceIdx = 0;
  List<String> _hashtags = ['#VioraAI', '#فن_بنفسجي', '#إبداع_ذكي'];

  static const _palettes = <List<Color>>[
    [Color(0xFF2E1065), Color(0xFF8B5CF6), Color(0xFFE879F9)],
    [Color(0xFF1E1B4B), Color(0xFF6366F1), Color(0xFFC084FC)],
    [Color(0xFF3B0764), Color(0xFFA855F7), Color(0xFFF472B6)],
    [Color(0xFF0F0524), Color(0xFF7C3AED), Color(0xFF38BDF8)],
  ];

  @override
  void initState() {
    super.initState();
    _genCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final draft = VioraScope.of(context).studioDraftPrompt;
    if (draft.isNotEmpty && _promptCtrl.text.isEmpty) {
      _promptCtrl.text = draft;
    }
  }

  @override
  void dispose() {
    _genCtrl.dispose();
    _promptCtrl.dispose();
    _captionCtrl.dispose();
    super.dispose();
  }

  Future<void> _runAiGeneration() async {
    setState(() {
      _deviceImages.clear();
      _activeDeviceIdx = 0;
      _isGenerating = true;
    });
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    setState(() {
      _isGenerating = false;
      _seed = DateTime.now().millisecondsSinceEpoch % 10000;
    });
  }

  Future<void> _pickImagesFromDevice(VioraStore store, AppStrings s) async {
    try {
      var picked = await DeviceImagePickerService.pickMultipleImages();
      if (picked.isEmpty) {
        final single = await DeviceImagePickerService.pickSingleImage();
        if (single != null) {
          picked = [single];
        }
      }
      if (picked.isNotEmpty && mounted) {
        setState(() {
          _deviceImages.addAll(picked);
          _activeDeviceIdx = _deviceImages.length - 1;
        });
        store.setStudioDeviceMode(true);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(s.t('تعذّر فتح معرض الصور على هذا الجهاز',
                'Unable to open device photo picker')),
          ),
        );
      }
    }
  }

  Future<void> _capturePhotoFromCamera(VioraStore store, AppStrings s) async {
    try {
      final picked = await DeviceImagePickerService.pickFromCamera();
      if (picked != null && mounted) {
        setState(() {
          _deviceImages.add(picked);
          _activeDeviceIdx = _deviceImages.length - 1;
        });
        store.setStudioDeviceMode(true);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(s.t('الكاميرا غير مدعومة أو مرفوضة على هذا الجهاز',
                'Camera unavailable on this device')),
          ),
        );
      }
    }
  }

  void _publishNow(
    BuildContext context,
    VioraStore store,
    AppStrings s,
    List<Color> activeColors,
  ) {
    final hasDeviceMedia = _deviceImages.isNotEmpty;
    final prompt = _promptCtrl.text.trim().isEmpty
        ? (hasDeviceMedia
            ? s.t('لقطة شخصية مرفوعة من الجهاز 📷💜',
                'Uploaded personal moment from device 📷💜')
            : s.t('بلورة أميثيست مضيئة بالذكاء الاصطناعي',
                'Luminous AI Amethyst Vision'))
        : _promptCtrl.text.trim();
    final cap = _captionCtrl.text.trim().isEmpty
        ? (hasDeviceMedia
            ? s.t('مشاركة جديدة من ألبومي بلمسة بنفسجية 💜📷',
                'Fresh upload from my gallery with violet vibes 💜📷')
            : store.generateAiCaption(prompt, toneIndex: 0))
        : _captionCtrl.text.trim();

    final customMedia = hasDeviceMedia
        ? _deviceImages
            .map(
              (img) => MediaContent(
                memoryBytes: img.bytes,
                palette: activeColors,
                filterOverlay: VioraColors.electricViolet,
                filterIntensity: _purpleTint,
              ),
            )
            .toList()
        : null;

    store.publishAiCreation(
      prompt: prompt,
      captionAr: cap,
      captionEn: cap,
      style: _selectedStyle,
      palette: activeColors,
      aspectRatio: _aspectRatio,
      hashtags: _hashtags,
      asStory: _publishAsStory,
      topic: _selectedTopic,
      customMediaItems: customMedia,
      isAiGenerated: !hasDeviceMedia,
    );
    setState(() {
      _deviceImages.clear();
      _activeDeviceIdx = 0;
      _captionCtrl.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _publishAsStory
              ? s.t('تمت إضافة قصتك بنجاح ⚡💜', 'Published to your Stories ⚡💜')
              : s.t('تم نشر منشورك في الرئيسية 💜🚀',
                  'Published live to Home Feed 💜🚀'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = VioraScope.of(context);
    final s = AppStrings(store.isArabic);
    final palette = context.viora;
    final activeColors = _palettes[_selectedPaletteIdx];

    final styles = [
      (
        GenerativeArtStyle.cosmicCrystal,
        s.t('كريستال أميثيست', 'Amethyst 3D'),
        Icons.diamond_outlined
      ),
      (
        GenerativeArtStyle.cyberRain,
        s.t('نيون سايبربانك', 'Cyber Neon'),
        Icons.bolt_rounded
      ),
      (
        GenerativeArtStyle.lavenderWaves,
        s.t('موجات لافندر', 'Lavender Wave'),
        Icons.waves_rounded
      ),
      (
        GenerativeArtStyle.amethystPortal,
        s.t('بوابة ضوئية', 'Violet Portal'),
        Icons.blur_circular_rounded
      ),
      (
        GenerativeArtStyle.neonDunes,
        s.t('كثبان الشفق', 'Dusk Dunes'),
        Icons.landscape_rounded
      ),
      (
        GenerativeArtStyle.auroraMesh,
        s.t('شفق أوركيد', 'Orchid Aurora'),
        Icons.auto_awesome
      ),
    ];

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverAppBar(
          pinned: true,
          expandedHeight: 112,
          backgroundColor: palette.bg,
          actions: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 10),
              child: FilledButton.icon(
                key: const Key('top_publish_btn'),
                style: FilledButton.styleFrom(
                  backgroundColor: VioraColors.royalPurple,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  minimumSize: Size.zero,
                ),
                icon: const Icon(Icons.rocket_launch_rounded, size: 15),
                label: Text(
                  s.t('نشر', 'Publish'),
                  style: const TextStyle(
                      fontSize: 12.5, fontWeight: FontWeight.w800),
                ),
                onPressed: () =>
                    _publishNow(context, store, s, activeColors),
              ),
            ),
          ],
          flexibleSpace: FlexibleSpaceBar(
            title: Text(
              store.preferDeviceStudioMode
                  ? s.t('نشر منشور / من الجهاز', 'Publish from Device')
                  : s.studioTitle,
              style: TextStyle(
                color: palette.textPrimary,
                fontWeight: FontWeight.w900,
                fontSize: 17,
              ),
            ),
            background: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    VioraColors.royalPurple.withValues(alpha: 0.42),
                    palette.bg,
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),
        ),

        // 1. Live AI Canvas Preview + Mode Toggle
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.studioSubtitle,
                    style:
                        TextStyle(color: palette.textSecondary, fontSize: 13)),
                const SizedBox(height: 12),

                // Top Source Mode Switcher: Device Upload vs AI Generation
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        key: const Key('mode_device_upload_chip'),
                        avatar: Icon(
                          Icons.photo_library_outlined,
                          size: 16,
                          color: store.preferDeviceStudioMode
                              ? Colors.white
                              : VioraColors.softOrchid,
                        ),
                        label: Text(s.t('نشر من الجهاز 📷', 'From Device 📷')),
                        selected: store.preferDeviceStudioMode,
                        showCheckmark: false,
                        selectedColor: VioraColors.royalPurple,
                        backgroundColor: palette.elevated,
                        labelStyle: TextStyle(
                          color: store.preferDeviceStudioMode
                              ? Colors.white
                              : palette.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                        ),
                        onSelected: (_) => store.setStudioDeviceMode(true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        key: const Key('mode_ai_studio_chip'),
                        avatar: Icon(
                          Icons.auto_awesome,
                          size: 16,
                          color: !store.preferDeviceStudioMode
                              ? Colors.white
                              : VioraColors.softOrchid,
                        ),
                        label: Text(s.t('توليد بالذكاء ✨', 'AI Studio ✨')),
                        selected: !store.preferDeviceStudioMode,
                        showCheckmark: false,
                        selectedColor: VioraColors.royalPurple,
                        backgroundColor: palette.elevated,
                        labelStyle: TextStyle(
                          color: !store.preferDeviceStudioMode
                              ? Colors.white
                              : palette.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                        ),
                        onSelected: (_) => store.setStudioDeviceMode(false),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Post vs Story Selector + Device Image Picker + Camera + Aspect Ratio
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ChoiceChip(
                      label: Text(s.t('منشور ✦', 'Post ✦')),
                      selected: !_publishAsStory,
                      selectedColor: VioraColors.royalPurple,
                      labelStyle: TextStyle(
                        color: !_publishAsStory
                            ? Colors.white
                            : palette.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                      onSelected: (_) =>
                          setState(() => _publishAsStory = false),
                    ),
                    ChoiceChip(
                      label: Text(s.t('ستوري ⚡', 'Story ⚡')),
                      selected: _publishAsStory,
                      selectedColor: VioraColors.royalPurple,
                      labelStyle: TextStyle(
                        color: _publishAsStory
                            ? Colors.white
                            : palette.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                      onSelected: (_) => setState(() {
                        _publishAsStory = true;
                        _aspectRatio = 0.78;
                      }),
                    ),
                    ActionChip(
                      key: const Key('pick_device_post_images_btn'),
                      avatar: const Icon(Icons.add_photo_alternate_outlined,
                          size: 16, color: Colors.white),
                      backgroundColor: VioraColors.royalPurple,
                      side: BorderSide.none,
                      label: Text(
                        s.t('اختيار من الجهاز 📷', 'Pick from Device 📷'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                      onPressed: () => _pickImagesFromDevice(store, s),
                    ),
                    if (store.preferDeviceStudioMode)
                      ActionChip(
                        avatar: const Icon(Icons.camera_alt_outlined,
                            size: 16, color: VioraColors.softOrchid),
                        backgroundColor: palette.elevated,
                        label: Text(
                          s.t('كاميرا 📸', 'Camera 📸'),
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                        onPressed: () => _capturePhotoFromCamera(store, s),
                      ),
                    ...(
                      [(1.0, '1:1'), (0.82, '4:5')]
                    ).map(
                      (item) => ActionChip(
                        label: Text(item.$2),
                        backgroundColor: (_aspectRatio - item.$1).abs() < 0.05
                            ? VioraColors.royalPurple
                            : palette.elevated,
                        labelStyle: TextStyle(
                          color: (_aspectRatio - item.$1).abs() < 0.05
                              ? Colors.white
                              : palette.textPrimary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                        onPressed: () =>
                            setState(() => _aspectRatio = item.$1),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Preview Box (Device Photo or Live AI Canvas)
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: AspectRatio(
                        aspectRatio: _aspectRatio,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (_deviceImages.isNotEmpty)
                              VioraMediaView(
                                media: MediaContent(
                                  memoryBytes: _deviceImages[
                                          _activeDeviceIdx.clamp(
                                              0, _deviceImages.length - 1)]
                                      .bytes,
                                  palette: activeColors,
                                  filterOverlay: VioraColors.electricViolet,
                                  filterIntensity: _purpleTint,
                                ),
                              )
                            else
                              AnimatedBuilder(
                                animation: _genCtrl,
                                builder: (_, __) => VioraMediaView(
                                  media: MediaContent(
                                    generativeStyle: _selectedStyle,
                                    palette: activeColors,
                                    seed: _seed,
                                    filterOverlay: VioraColors.electricViolet,
                                    filterIntensity: _purpleTint,
                                  ),
                                  animate: true,
                                  animationProgress: _genCtrl.value,
                                ),
                              ),
                            if (_isGenerating)
                              VioraGlassBox(
                                borderRadius: 0,
                                child: Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const CircularProgressIndicator(
                                        color: VioraColors.neonMagenta,
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        s.t('جاري نسج البلورات البنفسجية...',
                                            'Synthesizing violet diffusion...'),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            Positioned(
                              bottom: 12,
                              left: 12,
                              right: 12,
                              child: VioraGlassBox(
                                borderRadius: 14,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                child: Row(
                                  children: [
                                    const Icon(Icons.auto_awesome,
                                        color: VioraColors.softOrchid,
                                        size: 16),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _deviceImages.isNotEmpty
                                            ? s.t(
                                                'صورة من الجهاز (${_activeDeviceIdx + 1}/${_deviceImages.length}): ${_deviceImages[_activeDeviceIdx.clamp(0, _deviceImages.length - 1)].name}',
                                                'Device Photo (${_activeDeviceIdx + 1}/${_deviceImages.length}): ${_deviceImages[_activeDeviceIdx.clamp(0, _deviceImages.length - 1)].name}')
                                            : (_promptCtrl.text.isEmpty
                                                ? s.t(
                                                    'معاينة فورية • محرك Viora Diffusion v4',
                                                    'Live Preview • Viora Diffusion v4')
                                                : _promptCtrl.text),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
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
                  ),
                ),

                // Selected Device Images Carousel Strip
                if (_deviceImages.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 66,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _deviceImages.length + 1,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, idx) {
                        if (idx == _deviceImages.length) {
                          return InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => _pickImagesFromDevice(store, s),
                            child: Container(
                              width: 66,
                              decoration: BoxDecoration(
                                color: palette.elevated,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: VioraColors.electricViolet
                                      .withValues(alpha: 0.55),
                                ),
                              ),
                              child: const Icon(Icons.add_rounded,
                                  color: VioraColors.softOrchid),
                            ),
                          );
                        }
                        final item = _deviceImages[idx];
                        final selected = idx == _activeDeviceIdx;
                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            GestureDetector(
                              onTap: () =>
                                  setState(() => _activeDeviceIdx = idx),
                              child: Container(
                                width: 66,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: selected
                                        ? VioraColors.neonMagenta
                                        : palette.border,
                                    width: selected ? 2.2 : 1,
                                  ),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.memory(
                                    item.bytes,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              top: -4,
                              right: -4,
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _deviceImages.removeAt(idx);
                                    if (_activeDeviceIdx >=
                                            _deviceImages.length &&
                                        _activeDeviceIdx > 0) {
                                      _activeDeviceIdx =
                                          _deviceImages.length - 1;
                                    }
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: const BoxDecoration(
                                    color: VioraColors.liveCrimson,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.close_rounded,
                                      size: 13, color: Colors.white),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        // 2. Style Presets SliverGrid (AI mode only)
        if (!store.preferDeviceStudioMode) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Text(
                s.t('اختر الأسلوب الفني للذكاء', 'Select AI Artistic Style'),
                style: TextStyle(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.55,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, idx) {
                  final item = styles[idx];
                  final selected = item.$1 == _selectedStyle;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedStyle = item.$1),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient:
                            selected ? VioraGradients.primaryPurple : null,
                        color: selected ? null : palette.elevated,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color:
                              selected ? Colors.transparent : palette.border,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            item.$3,
                            size: 20,
                            color: selected
                                ? Colors.white
                                : VioraColors.softOrchid,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item.$2,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: selected
                                  ? Colors.white
                                  : palette.textPrimary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
                childCount: styles.length,
              ),
            ),
          ),
        ],

        // 3. Prompt, Color Harmony, AI Grading & Caption Tools
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 110),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!store.preferDeviceStudioMode) ...[
                  // Color Harmony Swatches
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.t('تناغم الألوان البنفسجية:',
                              'Violet Color Harmony:'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                      ...List.generate(_palettes.length, (i) {
                        final active = i == _selectedPaletteIdx;
                        return GestureDetector(
                          onTap: () =>
                              setState(() => _selectedPaletteIdx = i),
                          child: Container(
                            width: 28,
                            height: 28,
                            margin: const EdgeInsetsDirectional.only(start: 8),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(colors: _palettes[i]),
                              border: Border.all(
                                color: active
                                    ? Colors.white
                                    : Colors.transparent,
                                width: 2.5,
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],

                // Purple Aura Filter Slider
                Row(
                  children: [
                    const Icon(Icons.tune_rounded,
                        size: 18, color: VioraColors.softOrchid),
                    const SizedBox(width: 8),
                    Text(
                      s.t('توهج الأميثيست', 'Amethyst Glow'),
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    Expanded(
                      child: Slider(
                        value: _purpleTint,
                        min: 0.0,
                        max: 0.45,
                        activeColor: VioraColors.electricViolet,
                        onChanged: (v) => setState(() => _purpleTint = v),
                      ),
                    ),
                  ],
                ),

                if (!store.preferDeviceStudioMode) ...[
                  // Prompt Field + Enhance + Generate
                  TextField(
                    controller: _promptCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      hintText: s.promptHint,
                      filled: true,
                      fillColor: palette.elevated,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide(color: palette.border),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: VioraColors.softOrchid,
                            side: const BorderSide(
                                color: VioraColors.electricViolet),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          icon: const Icon(Icons.auto_fix_high_rounded,
                              size: 18),
                          label: Text(s.enhancePromptBtn),
                          onPressed: () {
                            setState(() {
                              _promptCtrl.text = store
                                  .generateEnhancedPrompt(_promptCtrl.text);
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: VioraColors.royalPurple,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          icon: const Icon(Icons.auto_awesome, size: 18),
                          label: Text(s.generateBtn),
                          onPressed: _runAiGeneration,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],

                // Caption + AI Writer + Hashtags
                TextField(
                  controller: _captionCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: s.t('اكتب وصف المنشور أو استخدم كاتب AI...',
                        'Write a caption or use AI Writer...'),
                    filled: true,
                    fillColor: palette.elevated,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide(color: palette.border),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.edit_note_rounded,
                          size: 16, color: VioraColors.softOrchid),
                      label: Text(s.aiCaptionBtn),
                      onPressed: () {
                        setState(() {
                          _captionCtrl.text = store.generateAiCaption(
                            _promptCtrl.text,
                            toneIndex: _captionTone % 3,
                          );
                          _captionTone++;
                        });
                      },
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.tag_rounded,
                          size: 16, color: VioraColors.neonMagenta),
                      label: Text(s.aiHashtagsBtn),
                      onPressed: () {
                        setState(() {
                          _hashtags = store.isArabic
                              ? [
                                  '#VioraAI',
                                  '#بنفسجي_ملكي',
                                  '#ذكاء_اصطناعي',
                                  '#تصميم_إبداعي',
                                ]
                              : [
                                  '#VioraAI',
                                  '#RoyalViolet',
                                  '#GenerativeArt',
                                  '#AmethystVibes',
                                ];
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  children: _hashtags
                      .map(
                        (h) => Chip(
                          label: Text(h,
                              style: const TextStyle(
                                  color: VioraColors.softOrchid,
                                  fontSize: 11.5)),
                          backgroundColor: palette.elevated,
                          side: BorderSide(color: palette.border),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 10),

                // AI Reach Prediction Box
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: palette.elevated,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: VioraColors.electricViolet.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.trending_up_rounded,
                          color: VioraColors.neonMagenta),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          s.t(
                            'توقع الذكاء: هذا التصميم يحقق +٤٤٪ تفاعلاً عند نشره الآن بوسوم بنفسجية ✨',
                            'AI Reach Forecast: +44% higher engagement expected if published right now ✨',
                          ),
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Post Topic Selector (Mixed/General, Computer Science, Research Methodology, AI Art)
                if (!_publishAsStory) ...[
                  Text(
                    s.t('تصنيف المنشور (يظهر في العام والفلتر المخصص):',
                        'Post Topic (appears in Mixed & typed filters):'),
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      (PostTopic.aiCreativity, s.t('إبداع AI ✨', 'AI Art ✨')),
                      (
                        PostTopic.computerScience,
                        s.t('علوم الحاسوب 💻', 'Computer Science 💻')
                      ),
                      (
                        PostTopic.researchMethodology,
                        s.t('منهجية البحث 📚', 'Research Method 📚')
                      ),
                      (PostTopic.general, s.t('منشور عام 🌐', 'General 🌐')),
                    ].map((entry) {
                      final selected = _selectedTopic == entry.$1;
                      return ChoiceChip(
                        label: Text(entry.$2),
                        selected: selected,
                        showCheckmark: false,
                        selectedColor: VioraColors.royalPurple,
                        backgroundColor: palette.elevated,
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : palette.textPrimary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) =>
                            setState(() => _selectedTopic = entry.$1),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                ],

                // Publish Button
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('publish_post_btn'),
                    style: FilledButton.styleFrom(
                      backgroundColor: VioraColors.royalPurple,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    onPressed: () =>
                        _publishNow(context, store, s, activeColors),
                    child: Text(
                      s.publishBtn,
                      style: const TextStyle(
                          fontWeight: FontWeight.w900, fontSize: 15),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
