import 'dart:async';
import 'package:flutter/material.dart';
import '../core/l10n/app_strings.dart';
import '../core/theme/viora_theme.dart';
import '../models/viora_models.dart';
import '../services/voice_audio_service.dart';
import '../state/viora_store.dart';
import '../widgets/sliver_helpers.dart';
import '../widgets/viora_artwork.dart';

/// Direct Chat screen with Sliver message timeline, voice note recording & playback,
/// shared post preview, emoji reactions, and AI Smart Replies + Tone Rewrite.
class ChatDetailScreen extends StatefulWidget {
  const ChatDetailScreen({super.key, required this.threadId});

  final String threadId;

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final TextEditingController _msgCtrl = TextEditingController();
  final VoiceAudioService _voiceService = VoiceAudioService();
  StreamSubscription<double>? _ampSub;

  String? _playingVoiceId;
  bool _isRecordingVoice = false;
  bool _isVoiceBusy = false;
  int _recordingSeconds = 0;
  Timer? _recordTimer;
  final List<double> _liveBars = List<double>.filled(14, 0.35, growable: true);

  double _safeBarHeight(double peak) {
    final safe = peak.isFinite ? peak.clamp(0.1, 1.0).toDouble() : 0.3;
    return 6.0 + (safe * 18.0);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) VioraScope.of(context).markThreadRead(widget.threadId);
    });
    _ampSub = _voiceService.amplitudeStream.listen((level) {
      if (!mounted || !_isRecordingVoice || !level.isFinite) return;
      final safeLevel = level.clamp(0.15, 1.0).toDouble();
      setState(() {
        _liveBars.removeAt(0);
        _liveBars.add(safeLevel);
      });
    });
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _ampSub?.cancel();
    _voiceService.dispose();
    _msgCtrl.dispose();
    super.dispose();
  }

  String _formatDuration(int totalSeconds) {
    final secs = totalSeconds < 1 ? 1 : totalSeconds;
    final mins = secs ~/ 60;
    final rem = secs % 60;
    return '$mins:${rem.toString().padLeft(2, '0')}';
  }

  void _send(VioraStore store, String text) {
    if (text.trim().isEmpty) return;
    store.sendDirectMessage(widget.threadId, text);
    _msgCtrl.clear();
  }

  Future<void> _startVoiceRecording(AppStrings s) async {
    if (_isVoiceBusy || _isRecordingVoice) return;
    _isVoiceBusy = true;
    try {
      await _voiceService.stopPlayback();
      if (_playingVoiceId != null && mounted) {
        setState(() => _playingVoiceId = null);
      }

      bool started = false;
      try {
        started = await _voiceService.startRecording();
      } catch (_) {
        started = false;
      }

      if (!mounted) return;
      if (!started) {
        final msg = _voiceService.lastFailureWasPermission
            ? s.t(
                'يرجى السماح بالوصول إلى الميكروفون لتسجيل رسالة صوتية 🎙️',
                'Please allow microphone access to record a voice message 🎙️',
              )
            : s.t(
                'تعذّر بدء التسجيل الصوتي؛ تأكد من توفر الميكروفون أو تشغيل التطبيق بعد إعادة بنائه 🎙️',
                'Could not start recording; verify microphone access or run a fresh app build 🎙️',
              );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg)),
        );
        return;
      }

      _recordTimer?.cancel();
      setState(() {
        _isRecordingVoice = true;
        _recordingSeconds = 1;
        for (var i = 0; i < _liveBars.length; i++) {
          _liveBars[i] = 0.35;
        }
      });
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted && _isRecordingVoice) {
          setState(() => _recordingSeconds++);
        }
      });
    } finally {
      _isVoiceBusy = false;
    }
  }

  Future<void> _cancelVoiceRecording() async {
    if (_isVoiceBusy) return;
    _isVoiceBusy = true;
    try {
      _recordTimer?.cancel();
      await _voiceService.cancelRecording();
      if (!mounted) return;
      setState(() {
        _isRecordingVoice = false;
        _recordingSeconds = 0;
      });
    } finally {
      _isVoiceBusy = false;
    }
  }

  Future<void> _sendVoiceRecording(VioraStore store) async {
    if (_isVoiceBusy || !_isRecordingVoice) return;
    _isVoiceBusy = true;
    try {
      _recordTimer?.cancel();
      final label = _formatDuration(_recordingSeconds);
      final peaks = _liveBars
          .map((e) => e.isFinite ? e.clamp(0.15, 1.0).toDouble() : 0.35)
          .toList();
      String? audioPath;
      try {
        audioPath = await _voiceService.stopRecording();
      } catch (_) {
        audioPath = null;
      }
      if (!mounted) return;
      setState(() {
        _isRecordingVoice = false;
        _recordingSeconds = 0;
      });
      store.sendVoiceMessage(
        widget.threadId,
        label,
        audioPath: audioPath,
        waveformBars: peaks,
      );
    } finally {
      _isVoiceBusy = false;
    }
  }

  Future<void> _toggleVoicePlayback(DirectMessage m, AppStrings s) async {
    if (_playingVoiceId == m.id) {
      await _voiceService.stopPlayback();
      if (mounted) setState(() => _playingVoiceId = null);
      return;
    }
    setState(() => _playingVoiceId = m.id);
    try {
      await _voiceService.playVoice(
        audioPath: m.voiceAudioPath,
        onComplete: () {
          if (mounted) {
            setState(() => _playingVoiceId = null);
          }
        },
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _playingVoiceId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            s.t('تعذّر تشغيل الرسالة الصوتية على هذا الجهاز',
                'Unable to play voice message on this device'),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = VioraScope.of(context);
    final s = AppStrings(store.isArabic);
    final palette = context.viora;

    final thread = store.threads.firstWhere(
      (t) => t.id == widget.threadId,
      orElse: () => store.threads.first,
    );
    final smartReplies = store.generateSmartReplyChips(thread);

    return Scaffold(
      backgroundColor: palette.bg,
      body: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverAppBar(
                  pinned: true,
                  backgroundColor: palette.surface,
                  titleSpacing: 0,
                  title: Row(
                    children: [
                      VioraAvatar(
                        user: thread.peer,
                        radius: 19,
                        showRing: false,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    store.isArabic
                                        ? thread.peer.displayNameAr
                                        : thread.peer.displayNameEn,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: palette.textPrimary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                VioraCreatorBadges(
                                  isVerified: thread.peer.isVerified,
                                  isAiCreator: thread.peer.isAiCreator,
                                ),
                              ],
                            ),
                            Text(
                              thread.isPinnedAi
                                  ? s.t('متصل دائماً • ذكاء فيورا',
                                      'Always online • Viora AI Core')
                                  : '@${thread.peer.username}',
                              style: const TextStyle(
                                color: VioraColors.softOrchid,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.videocam_outlined),
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              s.t('بدء مكالمة فيديو بنفسجية 🎥💜',
                                  'Starting Viora Video Call 🎥💜'),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),

                if (thread.messages.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            VioraAvatar(
                              user: thread.peer,
                              radius: 38,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              store.isArabic
                                  ? thread.peer.displayNameAr
                                  : thread.peer.displayNameEn,
                              style: TextStyle(
                                color: palette.textPrimary,
                                fontWeight: FontWeight.w900,
                                fontSize: 17,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '@${thread.peer.username}',
                              style: const TextStyle(
                                color: VioraColors.softOrchid,
                                fontSize: 12.5,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              s.t(
                                'ابدأ محادثتك النصية أو أرسل رسالة صوتية 💜🎙️',
                                'Start chatting or send a voice message 💜🎙️',
                              ),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: palette.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 16),
                    sliver: SliverList.builder(
                      itemCount: thread.messages.length,
                      itemBuilder: (context, index) {
                        final m = thread.messages[index];
                        return _MessageBubble(
                          message: m,
                          isPlayingVoice: _playingVoiceId == m.id,
                          onToggleVoice: () => _toggleVoicePlayback(m, s),
                          onReact: (emoji) =>
                              store.reactToMessage(thread.id, m.id, emoji),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),

          // AI Smart Reply Chips
          if (store.aiCopilotEnabled && !_isRecordingVoice)
            Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: smartReplies.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, idx) => ActionChip(
                  avatar: const Icon(Icons.auto_awesome,
                      size: 14, color: VioraColors.softOrchid),
                  backgroundColor: palette.elevated,
                  side: BorderSide(
                    color: VioraColors.electricViolet.withValues(alpha: 0.35),
                  ),
                  label: Text(
                    smartReplies[idx],
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onPressed: () => _send(store, smartReplies[idx]),
                ),
              ),
            ),

          // Message Input Bar / Purple Voice Recorder Bar
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: _isRecordingVoice
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: palette.elevated,
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(
                          color: VioraColors.neonMagenta.withValues(alpha: 0.6),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color:
                                VioraColors.electricViolet.withValues(alpha: 0.25),
                            blurRadius: 16,
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            key: const Key('voice_cancel_btn'),
                            tooltip: s.t('إلغاء', 'Cancel'),
                            icon: const Icon(Icons.delete_outline_rounded,
                                color: VioraColors.liveCrimson),
                            onPressed: _cancelVoiceRecording,
                          ),
                          const Icon(Icons.mic_rounded,
                              color: VioraColors.neonMagenta, size: 20),
                          const SizedBox(width: 6),
                          Text(
                            _formatDuration(_recordingSeconds),
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontWeight: FontWeight.w900,
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: List.generate(
                                _liveBars.length,
                                (i) => AnimatedContainer(
                                  duration: const Duration(milliseconds: 110),
                                  width: 3,
                                  height: _safeBarHeight(_liveBars[i]),
                                  decoration: BoxDecoration(
                                    gradient: VioraGradients.storyRing,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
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
                              key: const Key('voice_send_btn'),
                              tooltip: s.t('إرسال صوتية', 'Send Voice Note'),
                              icon: const Icon(Icons.send_rounded,
                                  color: Colors.white, size: 19),
                              onPressed: () => _sendVoiceRecording(store),
                            ),
                          ),
                        ],
                      ),
                    )
                  : Row(
                      children: [
                        IconButton(
                          tooltip: s.t('تحسين الصياغة بـ AI', 'AI Polish Tone'),
                          icon: const Icon(Icons.auto_fix_high_rounded,
                              color: VioraColors.softOrchid),
                          onPressed: () {
                            final cur = _msgCtrl.text.trim();
                            setState(() {
                              _msgCtrl.text = cur.isEmpty
                                  ? s.t(
                                      'أهلاً! أحببت جداً لمساتك البنفسجية اليوم 💜✨',
                                      'Hey! Absolutely loved your violet creative vibe today 💜✨')
                                  : '$cur ✨💜';
                            });
                          },
                        ),
                        Expanded(
                          child: TextField(
                            key: const Key('chat_text_field'),
                            controller: _msgCtrl,
                            onSubmitted: (v) => _send(store, v),
                            decoration: InputDecoration(
                              hintText: s.typeMessageHint,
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
                        const SizedBox(width: 6),
                        IconButton(
                          key: const Key('voice_record_btn'),
                          tooltip: s.t('رسالة صوتية', 'Record Voice Note'),
                          style: IconButton.styleFrom(
                            backgroundColor: palette.elevated,
                            side: BorderSide(
                              color: VioraColors.electricViolet
                                  .withValues(alpha: 0.45),
                            ),
                          ),
                          icon: const Icon(Icons.mic_rounded,
                              color: VioraColors.softOrchid, size: 21),
                          onPressed: () => _startVoiceRecording(s),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          decoration: const BoxDecoration(
                            gradient: VioraGradients.primaryPurple,
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            key: const Key('chat_send_btn'),
                            icon: const Icon(Icons.send_rounded,
                                color: Colors.white, size: 19),
                            onPressed: () => _send(store, _msgCtrl.text),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.isPlayingVoice,
    required this.onToggleVoice,
    required this.onReact,
  });

  final DirectMessage message;
  final bool isPlayingVoice;
  final VoidCallback onToggleVoice;
  final ValueChanged<String> onReact;

  @override
  Widget build(BuildContext context) {
    final palette = context.viora;
    final align = message.isFromMe
        ? AlignmentDirectional.centerEnd
        : AlignmentDirectional.centerStart;

    return Align(
      alignment: align,
      child: GestureDetector(
        onLongPress: () {
          showModalBottomSheet<void>(
            context: context,
            backgroundColor: palette.surface,
            builder: (ctx) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: ['💜', '🔥', '✨', '😂', '👏']
                    .map(
                      (e) => GestureDetector(
                        onTap: () {
                          Navigator.pop(ctx);
                          onReact(e);
                        },
                        child: Text(e, style: const TextStyle(fontSize: 30)),
                      ),
                    )
                    .toList(),
              ),
            ),
          );
        },
        child: Container(
          constraints: const BoxConstraints(maxWidth: 310),
          margin: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: message.isFromMe
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              if (message.sharedPostAsset != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  decoration: BoxDecoration(
                    color: palette.card,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: VioraColors.softOrchid.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(17)),
                        child: Image.asset(
                          message.sharedPostAsset!,
                          height: 150,
                          width: 240,
                          fit: BoxFit.cover,
                        ),
                      ),
                      if (message.sharedPostTitle != null)
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: Text(
                            message.sharedPostTitle!,
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  gradient:
                      message.isFromMe ? VioraGradients.primaryPurple : null,
                  color: message.isFromMe ? null : palette.elevated,
                  borderRadius: BorderRadius.circular(20),
                  border: message.isFromMe
                      ? null
                      : Border.all(color: palette.border),
                ),
                child: message.isVoiceNote
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GestureDetector(
                            key: Key('voice_play_btn_${message.id}'),
                            onTap: onToggleVoice,
                            child: CircleAvatar(
                              radius: 16,
                              backgroundColor: message.isFromMe
                                  ? Colors.white.withValues(alpha: 0.24)
                                  : VioraColors.royalPurple,
                              child: Icon(
                                isPlayingVoice
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          ...List.generate(
                            14,
                            (i) {
                              final peak = i < message.waveformBars.length
                                  ? message.waveformBars[i]
                                  : (0.25 + (((i * 7) % 16) / 22.0));
                              final safePeak = peak.isFinite
                                  ? peak.clamp(0.1, 1.0).toDouble()
                                  : 0.3;
                              return Container(
                                width: 3,
                                height: 6.0 + (safePeak * 18.0),
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 1.5),
                                decoration: BoxDecoration(
                                  color: isPlayingVoice
                                      ? VioraColors.neonMagenta
                                      : (message.isFromMe
                                          ? Colors.white
                                          : VioraColors.softOrchid),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              );
                            },
                          ),
                          const SizedBox(width: 10),
                          Text(
                            message.voiceDuration,
                            style: TextStyle(
                              color: message.isFromMe
                                  ? Colors.white
                                  : palette.textPrimary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      )
                    : Text(
                        message.text,
                        style: TextStyle(
                          color: message.isFromMe
                              ? Colors.white
                              : palette.textPrimary,
                          fontSize: 13.8,
                          height: 1.4,
                        ),
                      ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 4, left: 6, right: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      message.timeLabel,
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 10.5,
                      ),
                    ),
                    if (message.reaction != null) ...[
                      const SizedBox(width: 6),
                      Text(message.reaction!,
                          style: const TextStyle(fontSize: 13)),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
