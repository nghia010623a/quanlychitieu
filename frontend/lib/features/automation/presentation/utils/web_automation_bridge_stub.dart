import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import 'web_automation_types.dart';

/// Native mobile/desktop implementation using `speech_to_text` and `image_picker`.
class PlatformAutomationBridge {
  static stt.SpeechToText? _speech;
  static final ImagePicker _imagePicker = ImagePicker();
  static Completer<String?>? _activeSpeechCompleter;
  static String _latestWords = '';

  static bool get isSpeechSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.windows);

  static bool get isImagePickerSupported => true;

  static Future<String?> listenVietnameseSpeech({
    Duration timeout = const Duration(seconds: 15),
    void Function(String partial)? onPartialResult,
  }) async {
    if (!isSpeechSupported) {
      throw UnsupportedError(
        'Nhận diện giọng nói hiện hỗ trợ trên Android, iOS, macOS, Windows và trình duyệt Web.',
      );
    }

    final speech = _speech ??= stt.SpeechToText();
    final completer = Completer<String?>();
    _activeSpeechCompleter = completer;
    _latestWords = '';
    Timer? timer;

    void finish(String? text, [Object? error]) {
      timer?.cancel();
      if (identical(_activeSpeechCompleter, completer)) {
        _activeSpeechCompleter = null;
      }
      if (completer.isCompleted) return;
      if (error != null) {
        completer.completeError(error);
      } else {
        final trimmed = text?.trim();
        completer.complete(
          trimmed != null && trimmed.isNotEmpty ? trimmed : null,
        );
      }
    }

    try {
      final available = await speech.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            Future<void>.delayed(const Duration(milliseconds: 180), () {
              finish(_latestWords);
            });
          }
        },
        onError: (error) {
          final msg = error.errorMsg.toLowerCase();
          if (msg.contains('no_match') ||
              msg.contains('speech_timeout') ||
              msg.contains('cancel')) {
            finish(_latestWords);
            return;
          }
          if (msg.contains('permission')) {
            finish(
              null,
              Exception(
                'Ứng dụng chưa được cấp quyền Micro/Nhận diện giọng nói. Vui lòng bật quyền trong Cài đặt.',
              ),
            );
            return;
          }
          finish(
            null,
            Exception(
              'Không thể nhận diện giọng nói (${error.errorMsg}). Vui lòng thử lại.',
            ),
          );
        },
      );

      if (!available) {
        finish(
          null,
          Exception(
            'Thiết bị chưa bật dịch vụ nhận diện giọng nói hoặc chưa cấp quyền Micro.',
          ),
        );
        return await completer.future;
      }

      String? localeId;
      try {
        final locales = await speech.locales();
        for (final loc in locales) {
          final normalized = loc.localeId.toLowerCase().replaceAll('_', '-');
          if (normalized == 'vi-vn' || normalized.startsWith('vi-')) {
            localeId = loc.localeId;
            break;
          }
        }
        localeId ??= 'vi_VN';
      } catch (_) {
        localeId = 'vi_VN';
      }

      timer = Timer(timeout + const Duration(seconds: 2), () {
        speech.stop();
        finish(_latestWords);
      });

      await speech.listen(
        localeId: localeId,
        listenFor: timeout,
        pauseFor: const Duration(seconds: 3),
        listenOptions: stt.SpeechListenOptions(
          partialResults: true,
          cancelOnError: false,
          listenMode: stt.ListenMode.dictation,
        ),
        onResult: (result) {
          final words = result.recognizedWords.trim();
          if (words.isNotEmpty) {
            _latestWords = words;
            onPartialResult?.call(words);
          }
          if (result.finalResult) {
            finish(_latestWords);
          }
        },
      );
    } on PlatformException catch (e) {
      finish(
        null,
        Exception(
          e.message ?? 'Không thể khởi động Micro trên thiết bị. Vui lòng kiểm tra quyền Micro.',
        ),
      );
    } on MissingPluginException {
      finish(
        null,
        UnsupportedError(
          'Plugin nhận diện giọng nói chưa sẵn sàng trên nền tảng này.',
        ),
      );
    } catch (e) {
      finish(null, e);
    }

    return completer.future;
  }

  static Future<void> stopListening() async {
    try {
      await _speech?.stop();
    } catch (_) {}
    final completer = _activeSpeechCompleter;
    if (completer != null && !completer.isCompleted) {
      final trimmed = _latestWords.trim();
      completer.complete(trimmed.isNotEmpty ? trimmed : null);
      _activeSpeechCompleter = null;
    }
  }

  static Future<PickedReceiptImage?> pickReceiptImage({
    ReceiptImageSource source = ReceiptImageSource.gallery,
  }) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source == ReceiptImageSource.camera
            ? ImageSource.camera
            : ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked == null) return null;

      final bytes = await picked.readAsBytes();
      if (bytes.isEmpty) return null;

      final fileName = picked.name.trim().isNotEmpty
          ? picked.name.trim()
          : 'receipt.jpg';
      final mimeType = _resolveMimeType(picked.mimeType, fileName);

      return PickedReceiptImage(
        bytes: bytes,
        mimeType: mimeType,
        fileName: fileName,
      );
    } on PlatformException catch (e) {
      throw Exception(
        e.message ??
            'Không thể truy cập Camera/Thư viện ảnh. Vui lòng kiểm tra quyền trong Cài đặt.',
      );
    } on MissingPluginException {
      throw UnsupportedError(
        'Tính năng chọn ảnh hóa đơn chưa sẵn sàng trên nền tảng này.',
      );
    }
  }

  static String _resolveMimeType(String? rawMime, String fileName) {
    if (rawMime != null && rawMime.trim().isNotEmpty) {
      return rawMime.trim();
    }
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.heic') || lower.endsWith('.heif')) return 'image/heic';
    return 'image/jpeg';
  }
}
