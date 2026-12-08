import 'web_automation_types.dart';

/// Fallback bridge for non-web platforms and Flutter test environments.
class PlatformAutomationBridge {
  static bool get isSpeechSupported => false;
  static bool get isImagePickerSupported => false;

  static Future<String?> listenVietnameseSpeech({
    Duration timeout = const Duration(seconds: 12),
  }) async {
    throw UnsupportedError(
      'Nhận diện giọng nói Web Speech API chỉ hoạt động trên trình duyệt web hỗ trợ (Chrome / Edge).',
    );
  }

  static Future<PickedReceiptImage?> pickReceiptImage() async {
    throw UnsupportedError(
      'Tính năng chọn ảnh hóa đơn trực tiếp hiện hỗ trợ trên trình duyệt Web.',
    );
  }
}
