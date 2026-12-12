import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:record/record.dart';
import 'package:viora_ai/main.dart';
import 'package:viora_ai/models/viora_models.dart';
import 'package:viora_ai/screens/activity_screen.dart';
import 'package:viora_ai/screens/ai_studio_screen.dart';
import 'package:viora_ai/screens/direct_messages_screen.dart';
import 'package:viora_ai/services/device_image_picker.dart';
import 'package:viora_ai/services/voice_audio_service.dart';
import 'package:viora_ai/state/viora_store.dart';

// Minimal valid 1x1 purple PNG bytes for MemoryImage / Image.memory testing.
final Uint8List _samplePngBytes = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x68, 0x60, 0xF8, 0xCF,
  0x00, 0x00, 0x02, 0x02, 0x01, 0x83, 0x4B, 0x87, 0xF9, 0x41, 0x00, 0x00,
  0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

class _FakeRecordPlatform implements RecordPlatform {
  final List<String> calls = [];
  bool throwOnCreate = false;
  bool permitMic = true;
  double ampValue = -12.0;
  String? startedPath;

  @override
  Future<void> create(String recorderId) async {
    calls.add('create');
    if (throwOnCreate) {
      throw MissingPluginException('Simulated missing plugin');
    }
  }

  @override
  Future<bool> hasPermission(String recorderId, {bool request = true}) async {
    calls.add('hasPermission');
    return permitMic;
  }

  @override
  Future<bool> isEncoderSupported(
      String recorderId, AudioEncoder encoder) async {
    calls.add('isEncoderSupported:${encoder.name}');
    return encoder == AudioEncoder.opus || encoder == AudioEncoder.wav;
  }

  @override
  Future<void> start(String recorderId, RecordConfig config,
      {required String path}) async {
    calls.add('start:${config.encoder.name}');
    startedPath = path;
  }

  @override
  Future<Amplitude> getAmplitude(String recorderId) async {
    return Amplitude(current: ampValue, max: ampValue);
  }

  @override
  Future<String?> stop(String recorderId) async {
    calls.add('stop');
    return startedPath;
  }

  @override
  Future<void> cancel(String recorderId) async {
    calls.add('cancel');
  }

  @override
  Future<void> dispose(String recorderId) async {
    calls.add('dispose');
  }

  @override
  Future<bool> isPaused(String recorderId) async => false;

  @override
  Future<bool> isRecording(String recorderId) async => false;

  @override
  Future<void> pause(String recorderId) async {}

  @override
  Future<void> resume(String recorderId) async {}

  @override
  Future<Stream<Uint8List>> startStream(
      String recorderId, RecordConfig config) async {
    return const Stream.empty();
  }

  @override
  Future<List<InputDevice>> listInputDevices(String recorderId) async =>
      const [];

  @override
  Stream<RecordState> onStateChanged(String recorderId) => const Stream.empty();

  @override
  RecordIos? getIos(String recorderId) => null;
}

void main() {
  testWidgets('Viora AI launches in Arabic Purple Sliver Home Feed & navigates tabs',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.reset();
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
    });

    final store = VioraStore();
    await tester.pumpWidget(VioraApp(store: store));
    await tester.pumpAndSettle();

    // Home Feed branding, AI daily brief & Sliver widgets
    expect(find.text('Ranya'), findsOneWidget);
    expect(find.byType(CustomScrollView), findsWidgets);
    expect(find.byType(SliverAppBar), findsWidgets);

    // Filter chips work: mixed/all, Computer Science, Research Methodology, General
    await tester.ensureVisible(find.text('علوم الحاسوب 💻'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('علوم الحاسوب 💻'));
    await tester.pumpAndSettle();
    expect(store.selectedCategory, PostCategory.computerScience);
    expect(store.filteredFeedPosts.every((p) => p.topic == PostTopic.computerScience), isTrue);
    expect(store.filteredFeedPosts.length, greaterThanOrEqualTo(2));

    await tester.ensureVisible(find.text('منهجية البحث 📚'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('منهجية البحث 📚'));
    await tester.pumpAndSettle();
    expect(store.selectedCategory, PostCategory.researchMethod);
    expect(store.filteredFeedPosts.every((p) => p.topic == PostTopic.researchMethodology), isTrue);
    expect(store.filteredFeedPosts.length, greaterThanOrEqualTo(2));

    await tester.ensureVisible(find.text('إبداعات AI'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إبداعات AI'));
    await tester.pumpAndSettle();
    expect(store.selectedCategory, PostCategory.aiArt);

    await tester.ensureVisible(find.text('الكل (منوّع)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الكل (منوّع)'));
    await tester.pumpAndSettle();
    expect(store.selectedCategory, PostCategory.all);
    expect(store.filteredFeedPosts.length, store.allPosts.length);

    // Navigate to Explore
    await tester.tap(find.text('استكشاف'));
    await tester.pumpAndSettle();
    expect(find.text('اكتشف بالذكاء'), findsOneWidget);

    // Navigate to AI Studio & publish a new post
    await tester.tap(find.byKey(const Key('nav_ai_studio')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('استوديو Ranya الذكي'), findsOneWidget);

    final initialCount = store.allPosts.length;
    store.publishAiCreation(
      prompt: 'قصر بنفسجي عائم تحت القمر',
      captionAr: 'اختبار نشر منشور جديد بالذكاء 💜',
      captionEn: 'Test AI Post 💜',
      style: GenerativeArtStyle.cosmicCrystal,
      palette: const [Color(0xFF4C1D95), Color(0xFF8B5CF6), Color(0xFFE879F9)],
      aspectRatio: 1.0,
      hashtags: const ['#VioraTest'],
      asStory: false,
    );
    await tester.pumpAndSettle();
    expect(store.allPosts.length, initialCount + 1);
    expect(store.currentTab, 0);

    // Navigate to Reels
    await tester.tap(find.text('ريلز'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('ترجمة AI فورية'), findsOneWidget);

    // Navigate to Profile (NestedScrollView + SliverOverlapAbsorber/Injector)
    await tester.tap(find.byKey(const Key('nav_profile')));
    await tester.pumpAndSettle();
    expect(find.byType(NestedScrollView), findsOneWidget);
    expect(find.text('تعديل الملف'), findsOneWidget);

    // Edit Personal Name, Username & Profile Picture
    await tester.tap(find.text('تعديل الملف'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('edit_display_name_field')),
      'علاء المبدع • CS',
    );
    await tester.enterText(
      find.byKey(const Key('edit_username_field')),
      'alaa.cs.research',
    );
    await tester.tap(find.byKey(const Key('avatar_option_2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save_profile_btn')));
    await tester.pumpAndSettle();

    expect(store.currentUser.displayNameAr, 'علاء المبدع • CS');
    expect(store.currentUser.username, 'alaa.cs.research');
    expect(store.currentUser.avatarAsset, 'assets/images/post_cs_code.jpg');
    expect(find.text('علاء المبدع • CS'), findsOneWidget);

    // Toggle theme & language cleanly via store
    store.toggleThemeMode();
    store.toggleLocale();
    await tester.pumpAndSettle();
    expect(store.isDarkMode, isFalse);
    expect(store.isArabic, isFalse);
  });

  testWidgets('Viora AI DMs, Copilot & Activity Sliver screens render & interact',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.reset();
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
    });

    final store = VioraStore();
    await tester.pumpWidget(
      VioraScope(
        store: store,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Column(
              children: [
                ElevatedButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const ActivityScreen(),
                    ),
                  ),
                  child: const Text('Activity'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const DirectMessagesScreen(),
                    ),
                  ),
                  child: const Text('DMs'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    // Open Activity screen
    await tester.tap(find.text('Activity'));
    await tester.pumpAndSettle();
    expect(find.text('اليوم'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    // Open Direct Messages screen
    await tester.tap(find.text('DMs'));
    await tester.pumpAndSettle();
    expect(find.text('الرسائل والملاحظات'), findsOneWidget);
    expect(find.text('مساعد فيورا الذكي 🤖'), findsOneWidget);

    // Open Viora Copilot AI Chat & verify smart reply
    await tester.tap(find.text('مساعد فيورا الذكي 🤖'));
    await tester.pumpAndSettle();
    expect(find.text('متصل دائماً • ذكاء فيورا'), findsOneWidget);
    await tester.tap(find.text('اقترح لي فكرة ريل بنفسجي ترند ✨'));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();
    expect(find.textContaining('فكرة ريل مقترحة لك اليوم'), findsOneWidget);
  });

  testWidgets('Post AI Vision breakdown, Comments SliverAnimatedList & Story Poll',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.reset();
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
    });

    final store = VioraStore();
    await tester.pumpWidget(VioraApp(store: store));
    await tester.pumpAndSettle();

    // Open Comments sheet on first post and add an AI smart comment
    await tester.tap(find.byIcon(Icons.mode_comment_outlined).first);
    await tester.pumpAndSettle();
    expect(find.text('اقتراحات تعليق ذكية AI'), findsOneWidget);
    await tester.tap(find.text('إبداع خيالي! تدرجات البنفسجي ساحرة 💜✨'));
    await tester.pumpAndSettle();
    expect(find.text('إبداع خيالي! تدرجات البنفسجي ساحرة 💜✨'), findsWidgets);

    // Dismiss sheet & open AI Vision modal
    Navigator.of(tester.element(find.text('اقتراحات تعليق ذكية AI'))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('تحليل AI').first);
    await tester.pumpAndSettle();
    expect(find.text('تحليل الرؤية الذكية • Viora Vision'), findsOneWidget);
  });

  testWidgets('Pick device photo for Account Profile & Post upload from device',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.reset();
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
    });

    DeviceImagePickerService.debugOverrideSinglePicker = () async =>
        PickedDeviceImage(name: 'my_avatar.png', bytes: _samplePngBytes);
    DeviceImagePickerService.debugOverrideMultiPicker = () async => [
          PickedDeviceImage(name: 'my_device_photo.png', bytes: _samplePngBytes),
        ];
    addTearDown(() {
      DeviceImagePickerService.debugOverrideSinglePicker = null;
      DeviceImagePickerService.debugOverrideMultiPicker = null;
    });

    final store = VioraStore();
    await tester.pumpWidget(VioraApp(store: store));
    await tester.pumpAndSettle();

    // 1. Pick Account Profile Photo from device & save
    await tester.tap(find.byKey(const Key('nav_profile')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تعديل الملف'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pick_device_avatar_btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save_profile_btn')));
    await tester.pumpAndSettle();

    expect(store.currentUser.avatarBytes, isNotNull);
    expect(store.currentUser.avatarAsset, isNull);

    // 2. Pick Post photo from device in AI Studio & publish to Home Feed
    await tester.tap(find.byKey(const Key('nav_ai_studio')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const Key('pick_device_post_images_btn')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('my_device_photo.png'), findsOneWidget);

    final beforeCount = store.allPosts.length;
    await tester.scrollUntilVisible(
      find.byKey(const Key('publish_post_btn')),
      260,
      scrollable: find.descendant(
        of: find.byType(AiStudioScreen),
        matching: find.byType(Scrollable),
      ).first,
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('publish_post_btn')));
    await tester.pumpAndSettle();

    expect(store.allPosts.length, beforeCount + 1);
    expect(store.allPosts.first.mediaItems.first.memoryBytes, isNotNull);
    expect(store.allPosts.first.isAiGenerated, isFalse);
    expect(store.currentTab, 0);

    // 3. Edit App Name from Settings & verify Home Feed updates dynamically
    await tester.tap(find.byKey(const Key('nav_profile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('settings_app_name_field')),
      'MyAmethyst',
    );
    await tester.tap(find.byKey(const Key('save_app_name_btn')));
    await tester.pumpAndSettle();
    expect(store.appName, 'MyAmethyst');

    // Navigate back to Home & verify dynamic App Name + Quick Publish Sheet
    await tester.tap(find.text('الرئيسية'));
    await tester.pumpAndSettle();
    expect(find.text('MyAmethyst'), findsOneWidget);

    await tester.tap(find.byKey(const Key('home_quick_publish_btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('quick_publish_device_option')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(store.currentTab, 2);
    expect(store.preferDeviceStudioMode, isTrue);
  });

  testWidgets(
      'Voice message recording in chat & chatting with anyone via Note, Story, or Avatar',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.reset();
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
    });

    VoiceAudioService.debugUseTestStub = true;
    addTearDown(() => VoiceAudioService.debugUseTestStub = false);

    final store = VioraStore();
    await tester.pumpWidget(VioraApp(store: store));
    await tester.pumpAndSettle();

    // 1. Open Direct Messages, tap Omar's Note photo (who has no pre-existing thread)
    await tester.tap(find.byKey(const Key('home_dm_btn')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('note_user_u_omar')),
      120,
      scrollable: find.descendant(
        of: find.byKey(const Key('notes_tray_list')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('note_user_u_omar')));
    await tester.pumpAndSettle();
    expect(find.text('@omar.dunes'), findsWidgets);

    // Record and send a Voice Message in Omar's chat
    await tester.tap(find.byKey(const Key('voice_record_btn')));
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.byKey(const Key('voice_send_btn')));
    await tester.pumpAndSettle();

    final omarThread =
        store.threads.firstWhere((t) => t.peer.id == 'u_omar');
    final voiceMsg = omarThread.messages.last;
    expect(voiceMsg.isVoiceNote && voiceMsg.isFromMe, isTrue);
    expect(voiceMsg.voiceAudioPath, isNotNull);
    expect(voiceMsg.waveformBars.length, 14);

    // Play the recorded voice note & wait for completion
    await tester.tap(find.byKey(Key('voice_play_btn_${voiceMsg.id}')));
    await tester.pump();
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.pause_rounded), findsNothing);

    // Pop back to Home Feed (Arabic tooltip uses 'رجوع', so match BackButton directly)
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // 2. Open a Story (Layla) & tap her photo in StoryViewer to open chat
    await tester.tap(find.text('layla').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('story_author_avatar')), findsOneWidget);
    await tester.tap(find.byKey(const Key('story_author_avatar')));
    await tester.pumpAndSettle();
    expect(find.text('@layla.visions'), findsOneWidget);

    // Return to Home Feed
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    // 3. Tap Dr. Tarek's photo on his Computer Science post -> tap Chat Now
    await tester.ensureVisible(find.text('علوم الحاسوب 💻'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('علوم الحاسوب 💻'));
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(
      tester.element(find.byKey(const Key('post_avatar_p_cs_1'))),
      alignment: 0.4,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('post_avatar_p_cs_1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('avatar_sheet_chat_btn')));
    await tester.pumpAndSettle();
    expect(find.text('@dr.tarek.cs'), findsWidgets);
  });

  test('VoiceAudioService uses serialized RecordPlatform & guards NaN amplitudes',
      () async {
    VoiceAudioService.debugUseTestStub = false;
    final fake = _FakeRecordPlatform()..throwOnCreate = true;
    final service = VoiceAudioService(
      recordPlatform: fake,
      tempDirPathProvider: () async => r'C:\temp',
    );

    // 1. MissingPlugin / create error returns false gracefully without deadlock
    final firstStart = await service.startRecording();
    expect(firstStart, isFalse);
    expect(service.lastFailureWasPermission, isFalse);

    // 2. Subsequent call succeeds cleanly and filters NaN / -infinity amplitude
    fake.throwOnCreate = false;
    fake.ampValue = double.nan;
    final emitted = <double>[];
    final sub = service.amplitudeStream.listen(emitted.add);

    final secondStart = await service.startRecording();
    expect(secondStart, isTrue);

    await Future<void>.delayed(const Duration(milliseconds: 220));
    fake.ampValue = -6.0;
    await Future<void>.delayed(const Duration(milliseconds: 200));

    expect(emitted, isNotEmpty);
    expect(emitted.every((v) => v.isFinite && v >= 0.15 && v <= 1.0), isTrue);

    final stoppedPath = await service.stopRecording();
    expect(stoppedPath, isNotNull);
    expect(fake.calls, containsAll(['create', 'hasPermission', 'start:opus', 'stop']));

    await sub.cancel();
    await service.dispose();
    expect(fake.calls.last, 'dispose');
  });
}
