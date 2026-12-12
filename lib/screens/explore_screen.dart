import 'dart:ui';
import 'package:flutter/material.dart';
import '../core/l10n/app_strings.dart';
import '../core/theme/viora_theme.dart';
import '../models/viora_models.dart';
import '../state/viora_store.dart';
import '../widgets/post_card.dart';
import '../widgets/sliver_helpers.dart';
import '../widgets/viora_artwork.dart';

/// Explore & AI Visual Discovery showcasing advanced Flutter 3.x Slivers:
/// - SliverAppBar.large with stretch & gradient title
/// - Pinned frosted SliverPersistentHeader Search + AI Mood Chips
/// - SliverMainAxisGroup with sticky VioraStickySectionHeader
/// - SliverCrossAxisGroup + SliverCrossAxisExpanded (Instagram quilted mosaic!)
/// - SliverLayoutBuilder + SliverGrid adaptive gallery
/// - SliverFillRemaining AI empty state fallback
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  String _selectedMood = 'الكل';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openPostModal(BuildContext context, PostItem post) {
    final palette = context.viora;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.88,
        minChildSize: 0.5,
        maxChildSize: 0.96,
        builder: (ctx, scrollCtrl) => Container(
          decoration: BoxDecoration(
            color: palette.bg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: CustomScrollView(
            controller: scrollCtrl,
            slivers: [
              SliverAppBar(
                pinned: true,
                backgroundColor: palette.bg,
                automaticallyImplyLeading: false,
                title: Text(
                  '@${post.author.username}',
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              SliverToBoxAdapter(
                child: PostCard(post: post),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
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

    final moods = store.isArabic
        ? [
            'الكل',
            'علوم الحاسوب',
            'منهجية البحث',
            'عام',
            'سايبربانك',
            'كريستال',
            'معمار',
            'لافندر',
            'شفق'
          ]
        : [
            'All',
            'Computer Science',
            'Research Method',
            'General',
            'Cyberpunk',
            'Crystal',
            'Architecture',
            'Lavender',
            'Dusk'
          ];

    final filtered = store.allPosts.where((p) {
      final matchesQuery = _query.trim().isEmpty ||
          p.captionAr.toLowerCase().contains(_query.toLowerCase()) ||
          p.captionEn.toLowerCase().contains(_query.toLowerCase()) ||
          p.aiPrompt.toLowerCase().contains(_query.toLowerCase()) ||
          p.author.username.toLowerCase().contains(_query.toLowerCase()) ||
          p.hashtags.any((h) => h.toLowerCase().contains(_query.toLowerCase()));

      final isCsChip =
          _selectedMood == 'علوم الحاسوب' || _selectedMood == 'Computer Science';
      final isResChip =
          _selectedMood == 'منهجية البحث' || _selectedMood == 'Research Method';
      final isGenChip = _selectedMood == 'عام' || _selectedMood == 'General';

      final matchesMood = _selectedMood == moods.first ||
          (isCsChip && p.topic == PostTopic.computerScience) ||
          (isResChip && p.topic == PostTopic.researchMethodology) ||
          (isGenChip && p.topic == PostTopic.general) ||
          p.aiMoodTagsAr.any((t) => t.contains(_selectedMood)) ||
          p.aiMoodTagsEn.any(
              (t) => t.toLowerCase().contains(_selectedMood.toLowerCase())) ||
          p.captionAr.contains(_selectedMood) ||
          p.captionEn.toLowerCase().contains(_selectedMood.toLowerCase());

      return matchesQuery && matchesMood;
    }).toList();

    final spotlights = store.allPosts.take(4).toList();

    return CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        // 1. Large Stretchable Purple SliverAppBar
        SliverAppBar.large(
          pinned: true,
          stretch: true,
          backgroundColor: palette.bg,
          flexibleSpace: FlexibleSpaceBar(
            stretchModes: const [
              StretchMode.zoomBackground,
              StretchMode.fadeTitle,
            ],
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.explore_rounded,
                    size: 20, color: VioraColors.softOrchid),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    s.exploreTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                    ),
                  ),
                ),
              ],
            ),
            background: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    VioraColors.royalPurple.withValues(alpha: 0.36),
                    VioraColors.neonMagenta.withValues(alpha: 0.14),
                    palette.bg,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
          ),
        ),

        // 2. Pinned Frosted Glass AI Search Bar + Mood Chips
        SliverPersistentHeader(
          pinned: true,
          delegate: VioraPinnedHeaderDelegate(
            minHeight: 112,
            maxHeight: 112,
            builder: (context, shrinkOffset, overlapsContent) {
              return ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Container(
                    color: palette.bg.withValues(alpha: 0.88),
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                    child: Column(
                      children: [
                        Container(
                          height: 44,
                          decoration: BoxDecoration(
                            color: palette.elevated,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: VioraColors.softOrchid
                                  .withValues(alpha: 0.3),
                            ),
                          ),
                          child: TextField(
                            controller: _searchCtrl,
                            onChanged: (v) => setState(() => _query = v),
                            style: TextStyle(
                                color: palette.textPrimary, fontSize: 13.5),
                            decoration: InputDecoration(
                              hintText: s.exploreHint,
                              hintStyle: TextStyle(
                                  color: palette.textSecondary, fontSize: 12.5),
                              prefixIcon: const Icon(Icons.auto_awesome,
                                  color: VioraColors.softOrchid, size: 19),
                              suffixIcon: _query.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear_rounded,
                                          size: 18),
                                      onPressed: () {
                                        _searchCtrl.clear();
                                        setState(() => _query = '');
                                      },
                                    )
                                  : IconButton(
                                      tooltip: s.navStudio,
                                      icon: const Icon(
                                          Icons.camera_enhance_outlined,
                                          size: 19,
                                          color: VioraColors.softOrchid),
                                      onPressed: () => store.setTab(2),
                                    ),
                              border: InputBorder.none,
                              contentPadding:
                                  const EdgeInsets.symmetric(vertical: 11),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 34,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: moods.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 8),
                            itemBuilder: (_, idx) {
                              final mood = moods[idx];
                              final selected = _selectedMood == mood;
                              return ChoiceChip(
                                label: Text(mood),
                                selected: selected,
                                showCheckmark: false,
                                selectedColor: VioraColors.royalPurple,
                                backgroundColor: palette.elevated,
                                labelStyle: TextStyle(
                                  color: selected
                                      ? Colors.white
                                      : palette.textPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                                side: BorderSide(
                                  color: selected
                                      ? Colors.transparent
                                      : palette.border,
                                ),
                                onSelected: (_) =>
                                    setState(() => _selectedMood = mood),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        // 3. Trending AI Prompt Spotlights Carousel
        SliverToBoxAdapter(
          child: SizedBox(
            height: 152,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              scrollDirection: Axis.horizontal,
              itemCount: spotlights.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, idx) {
                final post = spotlights[idx];
                return GestureDetector(
                  onTap: () => _openPostModal(context, post),
                  child: Container(
                    width: 230,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: VioraColors.softOrchid.withValues(alpha: 0.35),
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(21),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          VioraMediaView(media: post.mediaItems.first),
                          Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Colors.transparent, Color(0xCC0A0514)],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                            ),
                          ),
                          Positioned(
                            top: 10,
                            left: 10,
                            child: VioraAiPill(
                              label: store.isArabic
                                  ? post.aiMoodTagsAr.first
                                  : post.aiMoodTagsEn.first,
                            ),
                          ),
                          Positioned(
                            left: 12,
                            right: 12,
                            bottom: 10,
                            child: Text(
                              store.isArabic ? post.captionAr : post.captionEn,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),

        if (filtered.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.auto_awesome,
                        size: 56, color: VioraColors.softOrchid),
                    const SizedBox(height: 12),
                    Text(
                      s.noResultsTitle,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: VioraColors.royalPurple,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 12),
                      ),
                      icon: const Icon(Icons.auto_fix_high_rounded),
                      label: Text(s.noResultsCta),
                      onPressed: () => store.setStudioRemixPrompt(_query),
                    ),
                  ],
                ),
              ),
            ),
          )
        else ...[
          // 4. SliverMainAxisGroup #1: Quilted Mosaic using SliverCrossAxisGroup!
          if (filtered.length >= 3)
            SliverMainAxisGroup(
              slivers: [
                SliverPersistentHeader(
                  pinned: true,
                  delegate: VioraPinnedHeaderDelegate(
                    minHeight: 62,
                    maxHeight: 62,
                    builder: (_, __, ___) => VioraStickySectionHeader(
                      title: s.trendingAi,
                      subtitle: s.t(
                        'تخطيط فسيفسائي حيّ بتقنية SliverCrossAxisGroup',
                        'Dynamic mosaic powered by SliverCrossAxisGroup',
                      ),
                      icon: Icons.local_fire_department_rounded,
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.all(10),
                  sliver: SliverCrossAxisGroup(
                    slivers: [
                      SliverCrossAxisExpanded(
                        flex: 1,
                        sliver: SliverList.list(
                          children: [
                            _ExploreTile(
                              post: filtered[0],
                              height: 156,
                              onTap: () => _openPostModal(context, filtered[0]),
                            ),
                            const SizedBox(height: 8),
                            _ExploreTile(
                              post: filtered[1],
                              height: 156,
                              onTap: () => _openPostModal(context, filtered[1]),
                            ),
                          ],
                        ),
                      ),
                      const SliverConstrainedCrossAxis(
                        maxExtent: 8,
                        sliver: SliverToBoxAdapter(child: SizedBox(width: 8)),
                      ),
                      SliverCrossAxisExpanded(
                        flex: 2,
                        sliver: SliverToBoxAdapter(
                          child: _ExploreTile(
                            post: filtered[2],
                            height: 320,
                            isFeaturedReel: true,
                            onTap: () => _openPostModal(context, filtered[2]),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

          // 5. SliverMainAxisGroup #2: Responsive Multi-Column SliverGrid
          SliverMainAxisGroup(
            slivers: [
              SliverPersistentHeader(
                pinned: true,
                delegate: VioraPinnedHeaderDelegate(
                  minHeight: 54,
                  maxHeight: 54,
                  builder: (_, __, ___) => VioraStickySectionHeader(
                    title: s.curatedForYou,
                    subtitle: s.t(
                      'شبكة استكشاف متجاوبة عبر SliverLayoutBuilder',
                      'Responsive visual grid via SliverLayoutBuilder',
                    ),
                    icon: Icons.auto_awesome,
                  ),
                ),
              ),
              SliverLayoutBuilder(
                builder: (context, constraints) {
                  final crossCount = constraints.crossAxisExtent > 900
                      ? 4
                      : (constraints.crossAxisExtent > 580 ? 3 : 2);
                  return SliverPadding(
                    padding: const EdgeInsets.fromLTRB(10, 10, 10, 96),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossCount,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        childAspectRatio: 0.85,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final post = filtered[index % filtered.length];
                          return _ExploreTile(
                            post: post,
                            onTap: () => _openPostModal(context, post),
                          );
                        },
                        childCount: filtered.length * 2,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _ExploreTile extends StatelessWidget {
  const _ExploreTile({
    required this.post,
    required this.onTap,
    this.height,
    this.isFeaturedReel = false,
  });

  final PostItem post;
  final VoidCallback onTap;
  final double? height;
  final bool isFeaturedReel;

  @override
  Widget build(BuildContext context) {
    final tile = GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          fit: StackFit.expand,
          children: [
            VioraMediaView(media: post.mediaItems.first),
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.transparent, Color(0xAA0A0514)],
                  stops: [0.55, 1.0],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
            if (isFeaturedReel)
              Positioned(
                top: 10,
                right: 10,
                child: VioraGlassBox(
                  borderRadius: 12,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.play_arrow_rounded,
                          color: Colors.white, size: 15),
                      SizedBox(width: 2),
                      Text(
                        'AI Reel',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else if (post.mediaItems.length > 1)
              const Positioned(
                top: 10,
                right: 10,
                child: Icon(Icons.collections_rounded,
                    color: Colors.white, size: 18),
              ),
            if (post.isAiGenerated)
              const Positioned(
                top: 10,
                left: 10,
                child: Icon(Icons.auto_awesome,
                    color: VioraColors.softOrchid, size: 16),
              ),
            Positioned(
              left: 10,
              right: 10,
              bottom: 8,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '@${post.author.username}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Icon(Icons.favorite_rounded,
                      color: VioraColors.neonMagenta, size: 13),
                  const SizedBox(width: 3),
                  Text(
                    formatCompactCount(post.likesCount),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    if (height != null) {
      return SizedBox(height: height, child: tile);
    }
    return tile;
  }
}
