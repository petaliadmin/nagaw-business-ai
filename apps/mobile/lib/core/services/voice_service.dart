import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../network/dio_client.dart';
import '../observability/observability.dart';

class VoiceTranscriptionResult {
  final String text;
  final String? language;
  final bool isFinal;
  const VoiceTranscriptionResult({
    required this.text,
    required this.isFinal,
    this.language,
  });
}

/// Voice capture service.
///
/// Two modes:
///   - Live STT via [speech_to_text] (preferred): emits partial transcripts
///     and sound-level updates while the user holds the mic button.
///   - Recorded fallback via [record]: captures audio to disk and uploads to
///     `/voice/transcribe` when the device STT engine is unavailable.
class VoiceService {
  VoiceService._();
  static final VoiceService instance = VoiceService._();

  final SpeechToText _speech = SpeechToText();
  final AudioRecorder _recorder = AudioRecorder();

  bool _initialized = false;
  bool _liveAvailable = false;
  bool _listening = false;
  bool _useFallback = false;
  String? _fallbackPath;

  final _levelController = StreamController<double>.broadcast();

  bool get isListening => _listening;
  bool get isLiveAvailable => _liveAvailable;
  bool get usingFallback => _useFallback;
  Stream<double> get soundLevels => _levelController.stream;

  Future<bool> init({
    void Function(String status)? onStatus,
    void Function(String error)? onError,
  }) async {
    if (_initialized) return _liveAvailable;

    final mic = await Permission.microphone.request();
    if (!mic.isGranted) {
      onError?.call('microphone_permission_denied');
      _initialized = true;
      _liveAvailable = false;
      return false;
    }

    try {
      _liveAvailable = await _speech.initialize(
        onStatus: (s) {
          if (s == 'done' || s == 'notListening') {
            _listening = false;
          }
          onStatus?.call(s);
        },
        onError: (SpeechRecognitionError e) {
          _listening = false;
          onError?.call(e.errorMsg);
        },
      );
    } on Object {
      _liveAvailable = false;
    }
    _initialized = true;
    return _liveAvailable;
  }

  /// Start capturing voice. Calls [onResult] for partial/final transcripts.
  /// If on-device STT is unavailable, falls back to recording a clip that
  /// will be uploaded to the backend on [stop].
  Future<bool> start({
    required void Function(VoiceTranscriptionResult result) onResult,
    String localeId = 'fr_FR',
  }) async {
    if (!_initialized) {
      await init();
    }
    if (_listening) return true;

    if (_liveAvailable) {
      _useFallback = false;
      _listening = true;
      await _speech.listen(
        onResult: (r) => onResult(VoiceTranscriptionResult(
          text: r.recognizedWords,
          isFinal: r.finalResult,
        )),
        onSoundLevelChange: (level) {
          if (!_levelController.isClosed) _levelController.add(level);
        },
        localeId: localeId,
        listenOptions: SpeechListenOptions(
          listenMode: ListenMode.dictation,
          partialResults: true,
          cancelOnError: true,
        ),
      );
      return true;
    }

    // Fallback: record audio for backend transcription.
    if (!await _recorder.hasPermission()) {
      return false;
    }
    final dir = await getTemporaryDirectory();
    final file = p.join(
      dir.path,
      'voice_${DateTime.now().millisecondsSinceEpoch}.m4a',
    );
    _fallbackPath = file;
    _useFallback = true;
    _listening = true;
    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 96000),
      path: file,
    );

    // Emit fake levels so the waveform animates while recording.
    unawaited(_emitFallbackLevels());
    return true;
  }

  Future<void> _emitFallbackLevels() async {
    while (_listening && _useFallback) {
      try {
        final amp = await _recorder.getAmplitude();
        // Map [-60..0] dBFS roughly to [0..1]
        final norm = ((amp.current + 60) / 60).clamp(0.0, 1.0);
        if (!_levelController.isClosed) _levelController.add(norm);
      } on Object {
        // amplitude unavailable on this platform — skip this tick.
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  /// Stop capture. Returns the final transcript (live STT) or uploads the
  /// recorded clip to the backend (`/voice/transcribe`) and returns the
  /// transcribed text.
  Future<VoiceTranscriptionResult?> stop({String languageHint = 'fr'}) async {
    if (!_listening) return null;
    _listening = false;

    if (!_useFallback) {
      await _speech.stop();
      return null;
    }

    final path = await _recorder.stop();
    _useFallback = false;
    if (path == null) return null;
    return _uploadToBackend(File(path), languageHint: languageHint);
  }

  Future<void> cancel() async {
    if (!_listening) return;
    _listening = false;
    if (_useFallback) {
      try {
        await _recorder.cancel();
      } on Object {
        // recorder may already be stopped — ignore.
      }
      if (_fallbackPath != null) {
        try {
          await File(_fallbackPath!).delete();
        } on Object {
          // tmp file already removed — ignore.
        }
      }
      _useFallback = false;
    } else {
      await _speech.cancel();
    }
  }

  Future<VoiceTranscriptionResult?> _uploadToBackend(
    File file, {
    required String languageHint,
  }) async {
    try {
      final form = FormData.fromMap({
        'file': await MultipartFile.fromFile(file.path, filename: p.basename(file.path)),
        'languageHint': languageHint,
      });
      final res = await DioClient.instance.dio.post<Map<String, dynamic>>(
        '/voice/transcribe',
        data: form,
        options: Options(contentType: 'multipart/form-data'),
      );
      final data = res.data;
      if (data == null) return null;
      return VoiceTranscriptionResult(
        text: (data['text'] as String?) ?? '',
        language: data['language'] as String?,
        isFinal: true,
      );
    } on Object catch (e, st) {
      await Observability.captureException(e, stackTrace: st, hint: 'voice.upload');
      return null;
    } finally {
      try {
        await file.delete();
      } on Object {
        // tmp file already removed — ignore.
      }
    }
  }

  Future<void> dispose() async {
    await _levelController.close();
    await _recorder.dispose();
  }
}
