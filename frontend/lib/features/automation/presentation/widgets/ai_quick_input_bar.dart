import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../transactions/domain/repositories/category_repository.dart';
import '../../../wallets/domain/repositories/wallet_repository.dart';
import '../../data/datasources/ai_transaction_data_source.dart';
import '../utils/web_automation_bridge.dart';
import 'ai_review_modal.dart';

/// AI Quick Input Bar supporting:
/// 1. Natural language Vietnamese entry (splits multiple transactions)
/// 2. Web Speech API Vietnamese voice input
/// 3. Receipt OCR image upload / camera capture
class AiQuickInputBar extends StatefulWidget {
  const AiQuickInputBar({
    required this.aiDataSource,
    required this.walletRepository,
    required this.categoryRepository,
    this.onTransactionsSaved,
    this.compact = false,
    this.voiceInputOverride,
    this.receiptPickerOverride,
    super.key,
  });

  final AiTransactionDataSource aiDataSource;
  final WalletRepository walletRepository;
  final CategoryRepository categoryRepository;
  final VoidCallback? onTransactionsSaved;
  final bool compact;

  /// Optional test hooks so widget tests can exercise voice & OCR without browser APIs.
  final Future<String?> Function()? voiceInputOverride;
  final Future<PickedReceiptImage?> Function()? receiptPickerOverride;

  @override
  State<AiQuickInputBar> createState() => _AiQuickInputBarState();
}

class _AiQuickInputBarState extends State<AiQuickInputBar> {
  final TextEditingController _controller = TextEditingController();
  bool _isAnalyzing = false;
  bool _isListening = false;
  String? _statusLabel;
  String? _errorMessage;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _analyzeText() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isAnalyzing) return;

    setState(() {
      _isAnalyzing = true;
      _statusLabel = 'AI đang tách giao dịch từ câu nhập...';
      _errorMessage = null;
    });

    try {
      final result = await widget.aiDataSource.parseNaturalLanguage(text);
      if (!mounted) return;
      setState(() {
        _isAnalyzing = false;
        _statusLabel = null;
      });

      final saved = await showAiReviewModal(
        context,
        aiDataSource: widget.aiDataSource,
        walletRepository: widget.walletRepository,
        categoryRepository: widget.categoryRepository,
        initialDrafts: result.drafts,
        headerSubtitle: 'Từ câu: "${result.originalText}"',
        warningMessage: result.warning,
      );

      if (saved == true && mounted) {
        _controller.clear();
        widget.onTransactionsSaved?.call();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Đã lưu ${result.drafts.length} giao dịch từ AI thành công!',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isAnalyzing = false;
        _statusLabel = null;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _handleVoiceInput() async {
    if (_isAnalyzing) return;
    if (_isListening) {
      await PlatformAutomationBridge.stopListening();
      return;
    }

    setState(() {
      _isListening = true;
      _errorMessage = null;
      _statusLabel = 'Đang nghe giọng nói tiếng Việt... (bấm lại để dừng)';
    });

    try {
      final transcript = widget.voiceInputOverride != null
          ? await widget.voiceInputOverride!()
          : await PlatformAutomationBridge.listenVietnameseSpeech(
              onPartialResult: (partial) {
                if (!mounted || partial.trim().isEmpty) return;
                _controller.text = partial.trim();
                _controller.selection = TextSelection.fromPosition(
                  TextPosition(offset: _controller.text.length),
                );
              },
            );
      if (!mounted) return;
      setState(() {
        _isListening = false;
        _statusLabel = null;
      });

      final finalText =
          (transcript != null && transcript.trim().isNotEmpty)
              ? transcript.trim()
              : _controller.text.trim();
      if (finalText.isNotEmpty) {
        _controller.text = finalText;
        await _analyzeText();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isListening = false;
        _statusLabel = null;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<ReceiptImageSource?> _pickReceiptSource() {
    return showModalBottomSheet<ReceiptImageSource>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Quét hóa đơn bằng AI',
                style: AppTypography.section,
              ),
              const SizedBox(height: 4),
              Text(
                'Chọn cách tải ảnh hóa đơn để AI tự động trích xuất giao dịch.',
                style: AppTypography.caption,
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primarySurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.camera_alt_rounded,
                    color: AppColors.navy,
                  ),
                ),
                title: const Text(
                  'Chụp ảnh hóa đơn',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
                subtitle: const Text('Mở camera chụp trực tiếp hóa đơn'),
                onTap: () =>
                    Navigator.pop(sheetContext, ReceiptImageSource.camera),
              ),
              ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primarySurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.photo_library_rounded,
                    color: AppColors.navy,
                  ),
                ),
                title: const Text(
                  'Chọn ảnh từ thư viện',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
                subtitle: const Text('Tải ảnh hóa đơn có sẵn trên máy'),
                onTap: () =>
                    Navigator.pop(sheetContext, ReceiptImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handlePickReceipt() async {
    if (_isAnalyzing || _isListening) return;

    setState(() {
      _errorMessage = null;
    });

    try {
      final PickedReceiptImage? picked;
      if (widget.receiptPickerOverride != null) {
        picked = await widget.receiptPickerOverride!();
      } else if (kIsWeb) {
        picked = await PlatformAutomationBridge.pickReceiptImage(
          source: ReceiptImageSource.camera,
        );
      } else {
        final source = await _pickReceiptSource();
        if (source == null || !mounted) return;
        picked = await PlatformAutomationBridge.pickReceiptImage(
          source: source,
        );
      }
      if (picked == null || !mounted) return;
      final selectedImage = picked;

      setState(() {
        _isAnalyzing = true;
        _statusLabel = 'AI đang đọc hóa đơn "${selectedImage.fileName}"...';
      });

      final ocrResult = await widget.aiDataSource.parseReceiptBase64(
        imageBase64: base64Encode(selectedImage.bytes),
        mimeType: selectedImage.mimeType,
        fileName: selectedImage.fileName,
      );

      if (!mounted) return;
      setState(() {
        _isAnalyzing = false;
        _statusLabel = null;
      });

      final saved = await showAiReviewModal(
        context,
        aiDataSource: widget.aiDataSource,
        walletRepository: widget.walletRepository,
        categoryRepository: widget.categoryRepository,
        initialDrafts: [ocrResult.draft],
        headerSubtitle: 'Hóa đơn: ${ocrResult.merchantName}',
        warningMessage: ocrResult.warning,
        receiptImageUrl: ocrResult.receiptImageUrl,
        receiptItems: ocrResult.items,
      );

      if (saved == true && mounted) {
        widget.onTransactionsSaved?.call();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã lưu giao dịch từ hóa đơn thành công!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isAnalyzing = false;
        _statusLabel = null;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: widget.compact
          ? const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: 6)
          : const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!widget.compact) ...[
            Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: AppColors.primarySurface,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    size: 15,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  'Nhập nhanh AI',
                  style: AppTypography.cardTitle.copyWith(fontSize: 14),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    'NLP • Giọng nói • Hóa đơn',
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.captionSmall.copyWith(
                      color: AppColors.slate,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('ai_quick_input_field'),
                  controller: _controller,
                  enabled: !_isAnalyzing,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _analyzeText(),
                  style: AppTypography.body,
                  decoration: InputDecoration(
                    hintText: 'VD: Ăn sáng 35k ví tiền mặt, đổ xăng 60k Momo',
                    hintStyle: AppTypography.caption.copyWith(
                      color: AppColors.placeholder,
                    ),
                    isDense: true,
                    filled: true,
                    fillColor: AppColors.background,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: AppRadii.controlBorder,
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: AppRadii.controlBorder,
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: AppRadii.controlBorder,
                      borderSide: const BorderSide(
                        color: AppColors.navy,
                        width: 1.4,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              _AiActionIconButton(
                key: const Key('ai_mic_button'),
                tooltip: 'Nhập bằng giọng nói (Tiếng Việt)',
                icon: _isListening ? Icons.mic_rounded : Icons.mic_none_rounded,
                backgroundColor:
                    _isListening ? AppColors.danger : AppColors.background,
                iconColor: _isListening ? AppColors.white : AppColors.navy,
                onTap: _isAnalyzing ? null : _handleVoiceInput,
              ),
              const SizedBox(width: 6),
              _AiActionIconButton(
                key: const Key('ai_receipt_button'),
                tooltip: 'Chụp / Tải ảnh hóa đơn (OCR)',
                icon: Icons.document_scanner_outlined,
                backgroundColor: AppColors.background,
                iconColor: AppColors.navy,
                onTap: _isAnalyzing ? null : _handlePickReceipt,
              ),
              const SizedBox(width: 6),
              _AiActionIconButton(
                key: const Key('ai_send_button'),
                tooltip: 'Phân tích giao dịch với AI',
                icon: Icons.send_rounded,
                backgroundColor: AppColors.primary,
                iconColor: AppColors.navy,
                onTap: _isAnalyzing ? null : _analyzeText,
              ),
            ],
          ),
          if (_statusLabel != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    _statusLabel!,
                    style: AppTypography.captionSmall.copyWith(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (_errorMessage != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 15,
                  color: AppColors.danger,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: AppTypography.captionSmall.copyWith(
                      color: AppColors.danger,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _AiActionIconButton extends StatelessWidget {
  const _AiActionIconButton({
    required this.tooltip,
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
    this.onTap,
    super.key,
  });

  final String tooltip;
  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: backgroundColor,
        borderRadius: AppRadii.controlBorder,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadii.controlBorder,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, size: 19, color: iconColor),
          ),
        ),
      ),
    );
  }
}
