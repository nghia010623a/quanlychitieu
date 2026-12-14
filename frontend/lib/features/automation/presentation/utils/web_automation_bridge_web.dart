import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'web_automation_types.dart';

/// Web implementation using browser native Web Speech API (`vi-VN`)
/// and `<input type="file" accept="image/*" capture="environment">`.
class PlatformAutomationBridge {
  static JSObject? _activeRecognition;
  static Completer<String?>? _activeCompleter;

  static JSFunction? _speechCtor() {
    final w = globalContext;
    final primary = w['SpeechRecognition'];
    if (primary != null && primary.isA<JSFunction>()) {
      return primary as JSFunction;
    }
    final webkit = w['webkitSpeechRecognition'];
    if (webkit != null && webkit.isA<JSFunction>()) {
      return webkit as JSFunction;
    }
    return null;
  }

  static bool get isSpeechSupported => _speechCtor() != null;
  static bool get isImagePickerSupported => true;

  static Future<String?> listenVietnameseSpeech({
    Duration timeout = const Duration(seconds: 12),
    void Function(String partial)? onPartialResult,
  }) async {
    final ctor = _speechCtor();
    if (ctor == null) {
      throw UnsupportedError(
        'Trình duyệt hiện tại chưa hỗ trợ Web Speech API. Vui lòng dùng Chrome hoặc Edge.',
      );
    }

    final recognition = ctor.callAsConstructor<JSObject>();
    recognition['lang'] = 'vi-VN'.toJS;
    recognition['interimResults'] = false.toJS;
    recognition['continuous'] = false.toJS;
    recognition['maxAlternatives'] = 1.toJS;

    final completer = Completer<String?>();
    _activeRecognition = recognition;
    _activeCompleter = completer;
    Timer? timer;

    void finish(String? text, [Object? error]) {
      timer?.cancel();
      if (identical(_activeRecognition, recognition)) {
        _activeRecognition = null;
        _activeCompleter = null;
      }
      if (completer.isCompleted) return;
      if (error != null) {
        completer.completeError(error);
      } else {
        completer.complete(text);
      }
    }

    recognition['onresult'] = ((JSObject event) {
      try {
        final results = event['results'] as JSObject?;
        final firstResult = results?.getProperty<JSObject?>(0.toJS);
        final firstAlt = firstResult?.getProperty<JSObject?>(0.toJS);
        final transcript = firstAlt?['transcript'] as JSString?;
        final text = transcript?.toDart.trim();
        if (text != null && text.isNotEmpty) {
          onPartialResult?.call(text);
        }
        finish(text);
      } catch (_) {
        finish(null);
      }
    }).toJS;

    recognition['onerror'] = ((JSObject event) {
      final errCode = (event['error'] as JSString?)?.toDart ?? 'unknown';
      if (errCode == 'no-speech' || errCode == 'aborted') {
        finish(null);
        return;
      }
      if (errCode == 'not-allowed' || errCode == 'service-not-allowed') {
        finish(
          null,
          Exception(
            'Trình duyệt chưa được cấp quyền Micro. Vui lòng cho phép quyền Micro để nhập bằng giọng nói.',
          ),
        );
        return;
      }
      finish(
        null,
        Exception('Không thể nhận diện giọng nói ($errCode). Vui lòng thử lại.'),
      );
    }).toJS;

    recognition['onend'] = (() {
      finish(null);
    }).toJS;

    timer = Timer(timeout, () {
      try {
        recognition.callMethod('stop'.toJS);
      } catch (_) {}
      finish(null);
    });

    try {
      recognition.callMethod('start'.toJS);
    } catch (_) {
      finish(
        null,
        Exception('Không thể khởi động Micro. Vui lòng thử lại.'),
      );
    }

    return completer.future;
  }

  static Future<void> stopListening() async {
    try {
      _activeRecognition?.callMethod('stop'.toJS);
    } catch (_) {}
    final completer = _activeCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.complete(null);
    }
    _activeRecognition = null;
    _activeCompleter = null;
  }

  static Future<PickedReceiptImage?> pickReceiptImage({
    ReceiptImageSource source = ReceiptImageSource.gallery,
  }) async {
    final document = globalContext['document'] as JSObject?;
    if (document == null) return null;

    final input = document.callMethod<JSObject>('createElement'.toJS, 'input'.toJS);
    input['type'] = 'file'.toJS;
    input['accept'] = 'image/jpeg,image/png,image/webp,image/*'.toJS;
    if (source == ReceiptImageSource.camera) {
      input.callMethod('setAttribute'.toJS, 'capture'.toJS, 'environment'.toJS);
    }

    final completer = Completer<PickedReceiptImage?>();

    void completeSafe(PickedReceiptImage? value) {
      if (!completer.isCompleted) {
        completer.complete(value);
      }
    }

    input['onchange'] = ((JSAny? _) {
      try {
        final files = input['files'] as JSObject?;
        final length = (files?['length'] as JSNumber?)?.toDartInt ?? 0;
        if (files == null || length <= 0) {
          completeSafe(null);
          return;
        }
        final file = files.callMethod<JSObject?>('item'.toJS, 0.toJS);
        if (file == null) {
          completeSafe(null);
          return;
        }
        final fileName = (file['name'] as JSString?)?.toDart ?? 'receipt.jpg';
        final rawType = (file['type'] as JSString?)?.toDart ?? 'image/jpeg';

        final readerCtor = globalContext['FileReader'] as JSFunction;
        final reader = readerCtor.callAsConstructor<JSObject>();
        reader['onload'] = ((JSAny? _) {
          try {
            final dataUrl = (reader['result'] as JSString?)?.toDart ?? '';
            final commaIdx = dataUrl.indexOf(',');
            if (commaIdx < 0) {
              completeSafe(null);
              return;
            }
            final b64 = dataUrl.substring(commaIdx + 1);
            final bytes = base64Decode(b64);
            final mime = rawType.isNotEmpty ? rawType : 'image/jpeg';
            completeSafe(
              PickedReceiptImage(
                bytes: bytes,
                mimeType: mime,
                fileName: fileName,
              ),
            );
          } catch (_) {
            completeSafe(null);
          }
        }).toJS;
        reader['onerror'] = ((JSAny? _) => completeSafe(null)).toJS;
        reader.callMethod('readAsDataURL'.toJS, file);
      } catch (_) {
        completeSafe(null);
      }
    }).toJS;

    input['oncancel'] = ((JSAny? _) => completeSafe(null)).toJS;

    input.callMethod('click'.toJS);
    return completer.future;
  }
}
