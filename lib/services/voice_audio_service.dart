import 'dart:async';
import 'dart:math' as math;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// Cross-platform microphone recorder and real audio playback service
/// supporting Android, iOS, Windows, macOS, Linux, and Web.
///
/// Drives [RecordPlatform] directly with a serialized async queue instead of
/// `AudioRecorder`'s unawaited constructor and global `_semaphore`, eliminating
/// re-entrant `_waitQueue` deadlocks and unhandled async creation errors.
class VoiceAudioService {
  VoiceAudioService({
    @visibleForTesting RecordPlatform? recordPlatform,
    @visibleForTesting Future<String> Function()? tempDirPathProvider,
  })  : _overridePlatform = recordPlatform,
        _tempDirPathProvider = tempDirPathProvider;

  /// When true (used in automated headless widget tests), simulates microphone
  /// capture and audio completion without invoking OS audio hardware plugins.
  static bool debugUseTestStub = false;

  static int _recorderSeq = 0;

  final RecordPlatform? _overridePlatform;
  final Future<String> Function()? _tempDirPathProvider;
  RecordPlatform get _platform => _overridePlatform ?? RecordPlatform.instance;

  String? _recorderId;
  bool _recorderCreated = false;
  bool _isRecording = false;
  bool _ampInFlight = false;
  bool _disposed = false;
  bool _permissionDenied = false;

  Future<void> _opTail = Future<void>.value();

  AudioPlayer? _player;
  StreamSubscription<void>? _completeSub;
  Timer? _ampTimer;
  Timer? _stubRecordAmpTimer;
  final StreamController<double> _amplitudeController =
      StreamController<double>.broadcast();
  Timer? _stubPlaybackTimer;

  Stream<double> get amplitudeStream => _amplitudeController.stream;

  /// True if the last failed [startRecording] call failed because the user or
  /// OS denied microphone permission (as opposed to missing hardware / plugin).
  bool get lastFailureWasPermission => _permissionDenied;

  AudioPlayer _ensurePlayer() => _player ??= AudioPlayer();

  Future<T> _serialize<T>(Future<T> Function() action) {
    final prev = _opTail;
    final gate = Completer<void>();
    _opTail = gate.future;
    return prev.whenComplete(() {}).then((_) => action()).whenComplete(() {
      if (!gate.isCompleted) {
        gate.complete();
      }
    });
  }

  Future<String> _ensureRecorderCreated() async {
    if (_recorderId != null && _recorderCreated) {
      return _recorderId!;
    }
    final id = _recorderId ??=
        'ranya_rec_${++_recorderSeq}_${DateTime.now().microsecondsSinceEpoch}';
    try {
      await _platform.create(id).timeout(const Duration(seconds: 8));
      _recorderCreated = true;
      return id;
    } catch (_) {
      _recorderId = null;
      _recorderCreated = false;
      rethrow;
    }
  }

  Future<void> _disposePlatformRecorderQuietly() async {
    final id = _recorderId;
    final created = _recorderCreated;
    _recorderId = null;
    _recorderCreated = false;
    _isRecording = false;
    if (id != null && created) {
      try {
        await _platform.dispose(id).timeout(const Duration(seconds: 5));
      } catch (_) {}
    }
  }

  Future<bool> startRecording() {
    _permissionDenied = false;
    if (_disposed) return Future<bool>.value(false);

    if (debugUseTestStub) {
      _isRecording = true;
      _stubRecordAmpTimer?.cancel();
      _stubRecordAmpTimer = Timer(const Duration(milliseconds: 150), () {
        if (_isRecording && !_disposed && !_amplitudeController.isClosed) {
          _amplitudeController.add(0.72);
        }
      });
      return Future<bool>.value(true);
    }

    return _serialize<bool>(() async {
      if (_disposed) return false;
      try {
        final id = await _ensureRecorderCreated();
        if (_disposed) {
          await _disposePlatformRecorderQuietly();
          return false;
        }

        final permitted = await _platform
            .hasPermission(id, request: true)
            .timeout(const Duration(seconds: 45));
        if (!permitted) {
          _permissionDenied = true;
          return false;
        }
        if (_disposed) {
          await _disposePlatformRecorderQuietly();
          return false;
        }

        AudioEncoder encoder = AudioEncoder.aacLc;
        String ext = 'm4a';
        if (!await _platform
            .isEncoderSupported(id, AudioEncoder.aacLc)
            .timeout(const Duration(seconds: 5))) {
          if (await _platform
              .isEncoderSupported(id, AudioEncoder.opus)
              .timeout(const Duration(seconds: 5))) {
            encoder = AudioEncoder.opus;
            ext = 'webm';
          } else {
            encoder = AudioEncoder.wav;
            ext = 'wav';
          }
        }

        final config = RecordConfig(
          encoder: encoder,
          bitRate: 128000,
          sampleRate: 44100,
          numChannels: 1,
        );

        String outputPath = '';
        if (!kIsWeb) {
          final rawBase = _tempDirPathProvider != null
              ? await _tempDirPathProvider()
              : (await getTemporaryDirectory()).path;
          final sep =
              defaultTargetPlatform == TargetPlatform.windows ? '\\' : '/';
          final base = rawBase.endsWith(sep)
              ? rawBase.substring(0, rawBase.length - 1)
              : rawBase;
          outputPath =
              '$base${sep}ranya_voice_${DateTime.now().millisecondsSinceEpoch}.$ext';
        }

        await _platform
            .start(id, config, path: outputPath)
            .timeout(const Duration(seconds: 12));

        if (_disposed) {
          try {
            await _platform.cancel(id).timeout(const Duration(seconds: 5));
          } catch (_) {}
          await _disposePlatformRecorderQuietly();
          return false;
        }

        _isRecording = true;
        _startAmplitudePolling();
        return true;
      } catch (e) {
        debugPrint('VoiceAudioService startRecording error: $e');
        _isRecording = false;
        _ampTimer?.cancel();
        _ampTimer = null;
        await _disposePlatformRecorderQuietly();
        return false;
      }
    });
  }

  void _startAmplitudePolling() {
    _ampTimer?.cancel();
    _ampTimer = Timer.periodic(const Duration(milliseconds: 140), (_) {
      if (!_isRecording || _disposed || _ampInFlight) return;
      _ampInFlight = true;
      _serialize<void>(() async {
        try {
          final id = _recorderId;
          if (!_isRecording || _disposed || !_recorderCreated || id == null) {
            return;
          }
          final amp =
              await _platform.getAmplitude(id).timeout(const Duration(seconds: 2));
          // Normalize dBFS (-48..0) into 0.15..1.0; guard against NaN/-inf
          // from silent Web AudioWorklet or Windows MediaFoundation chunks.
          final current = amp.current;
          final normalized = current.isFinite
              ? ((current + 48.0) / 48.0).clamp(0.15, 1.0).toDouble()
              : 0.25;
          if (_isRecording && !_amplitudeController.isClosed) {
            _amplitudeController.add(normalized);
          }
        } catch (_) {
          // Ignore transient amplitude read failures while recording stops/starts.
        } finally {
          _ampInFlight = false;
        }
      });
    });
  }

  Future<String?> stopRecording() {
    _ampTimer?.cancel();
    _ampTimer = null;
    _stubRecordAmpTimer?.cancel();
    _stubRecordAmpTimer = null;
    if (debugUseTestStub) {
      _isRecording = false;
      return Future<String?>.value('test_voice_stub.m4a');
    }

    return _serialize<String?>(() async {
      _isRecording = false;
      final id = _recorderId;
      if (id == null || !_recorderCreated) return null;
      try {
        return await _platform.stop(id).timeout(const Duration(seconds: 8));
      } catch (_) {
        return null;
      }
    });
  }

  Future<void> cancelRecording() {
    _ampTimer?.cancel();
    _ampTimer = null;
    _stubRecordAmpTimer?.cancel();
    _stubRecordAmpTimer = null;
    if (debugUseTestStub) {
      _isRecording = false;
      return Future<void>.value();
    }

    return _serialize<void>(() async {
      _isRecording = false;
      final id = _recorderId;
      if (id == null || !_recorderCreated) return;
      try {
        await _platform.cancel(id).timeout(const Duration(seconds: 5));
      } catch (_) {}
    });
  }

  Future<void> playVoice({
    String? audioPath,
    VoidCallback? onComplete,
  }) async {
    await stopPlayback();
    if (_disposed) return;

    if (debugUseTestStub) {
      _stubPlaybackTimer = Timer(const Duration(milliseconds: 600), () {
        onComplete?.call();
      });
      return;
    }

    final player = _ensurePlayer();
    await _completeSub?.cancel();
    _completeSub = player.onPlayerComplete.listen((_) {
      onComplete?.call();
    });

    if (audioPath != null && audioPath.isNotEmpty) {
      if (kIsWeb ||
          audioPath.startsWith('http') ||
          audioPath.startsWith('blob:')) {
        await player.play(UrlSource(audioPath));
      } else {
        await player.play(DeviceFileSource(audioPath));
      }
    } else {
      // Synthesize a gentle lavender synth chime for seeded demo voice notes.
      await player.play(BytesSource(_buildSoftSampleWav()));
    }
  }

  Future<void> stopPlayback() async {
    _stubPlaybackTimer?.cancel();
    _stubPlaybackTimer = null;
    if (debugUseTestStub) return;
    final player = _player;
    if (player != null) {
      try {
        await player.stop();
      } catch (_) {}
    }
  }

  /// Builds a clean 1.2s 16-bit mono PCM WAV chord for pre-seeded sample notes.
  Uint8List _buildSoftSampleWav() {
    const sampleRate = 22050;
    const durationSec = 1.2;
    final numSamples = (sampleRate * durationSec).round();
    final dataSize = numSamples * 2;
    final buffer = ByteData(44 + dataSize);

    void writeAscii(int offset, String text) {
      for (var i = 0; i < text.length; i++) {
        buffer.setUint8(offset + i, text.codeUnitAt(i));
      }
    }

    writeAscii(0, 'RIFF');
    buffer.setUint32(4, 36 + dataSize, Endian.little);
    writeAscii(8, 'WAVE');
    writeAscii(12, 'fmt ');
    buffer.setUint32(16, 16, Endian.little); // PCM
    buffer.setUint16(20, 1, Endian.little); // Linear PCM
    buffer.setUint16(22, 1, Endian.little); // Mono
    buffer.setUint32(24, sampleRate, Endian.little);
    buffer.setUint32(28, sampleRate * 2, Endian.little);
    buffer.setUint16(32, 2, Endian.little);
    buffer.setUint16(34, 16, Endian.little);
    writeAscii(36, 'data');
    buffer.setUint32(40, dataSize, Endian.little);

    for (var i = 0; i < numSamples; i++) {
      final t = i / sampleRate;
      final env = math.sin(math.pi * (t / durationSec));
      final wave = 0.5 * math.sin(2 * math.pi * 440 * t) +
          0.35 * math.sin(2 * math.pi * 554.37 * t) +
          0.25 * math.sin(2 * math.pi * 659.25 * t);
      final sample = (wave * env * 9000).round().clamp(-32767, 32767);
      buffer.setInt16(44 + i * 2, sample, Endian.little);
    }

    return buffer.buffer.asUint8List();
  }

  Future<void> dispose() async {
    _disposed = true;
    _isRecording = false;
    _stubPlaybackTimer?.cancel();
    _stubRecordAmpTimer?.cancel();
    _stubRecordAmpTimer = null;
    _ampTimer?.cancel();
    _ampTimer = null;
    await _completeSub?.cancel();
    if (!_amplitudeController.isClosed) {
      await _amplitudeController.close();
    }
    if (!debugUseTestStub) {
      await _serialize<void>(() async {
        await _disposePlatformRecorderQuietly();
      });
      final player = _player;
      _player = null;
      if (player != null) {
        try {
          await player.dispose();
        } catch (_) {}
      }
    }
  }
}
