import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_ng/app/di/app_dependencies.dart';
import 'package:flutter_ng/core/network/api_client.dart';
import 'package:flutter_ng/core/storage/auth_session.dart';
import 'package:flutter_ng/core/theme/app_theme.dart';
import 'package:flutter_ng/features/automation/automation.dart';
import 'package:flutter_ng/features/transactions/domain/entities/transaction.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

AuthSession _authenticatedSession() {
  final session = AuthSession.isolated();
  session.saveFromAuthResponse(<String, dynamic>{
    'accessToken': 'test-jwt-token',
    'refreshToken': 'test-refresh-token',
    'tokenType': 'Bearer',
    'user': <String, dynamic>{
      'userId': 1,
      'nickname': 'demo',
      'fullName': 'Demo User',
      'email': 'demo@keepoo.vn',
      'role': 'USER',
    },
  });
  return session;
}

void main() {
  group('ApiAiTransactionDataSource', () {
    test('parses multi-transaction NLP, OCR base64, and confirms batch', () async {
      final capturedPaths = <String>[];
      final mockClient = MockClient((request) async {
        capturedPaths.add('${request.method} ${request.url.path}');
        if (request.url.path == '/api/ai/transactions/parse-text') {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode(<String, dynamic>{
                'originalText': 'Ăn sáng 35k ví tiền mặt, đổ xăng 60k Momo',
                'drafts': [
                  {
                    'transactionType': 'EXPENSE',
                    'amount': 35000,
                    'title': 'Ăn sáng',
                    'note': '',
                    'walletId': 1,
                    'walletName': 'Ví tiền mặt',
                    'categoryId': 10,
                    'categoryName': 'Ăn uống',
                    'transactionTime': '2026-12-03T07:30:00',
                    'source': 'NLP',
                    'confidence': 0.96,
                  },
                  {
                    'transactionType': 'EXPENSE',
                    'amount': 60000,
                    'title': 'Đổ xăng',
                    'note': '',
                    'walletId': 2,
                    'walletName': 'Momo',
                    'categoryId': 11,
                    'categoryName': 'Di chuyển',
                    'transactionTime': '2026-12-03T08:00:00',
                    'source': 'NLP',
                    'confidence': 0.94,
                  },
                ],
                'warning': null,
              }),
            ),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }

        if (request.url.path == '/api/ai/transactions/parse-receipt-base64') {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode(<String, dynamic>{
                'merchantName': 'Highlands Coffee',
                'totalAmount': 79000,
                'transactionDate': '2026-12-03T09:15:00',
                'receiptImageUrl': '/api/receipts/abc123.jpg',
                'items': [
                  {'name': 'Phin Sữa Đá', 'quantity': 1, 'amount': 45000},
                  {'name': 'Bánh mì que', 'quantity': 1, 'amount': 34000},
                ],
                'draft': {
                  'transactionType': 'EXPENSE',
                  'amount': 79000,
                  'title': 'Highlands Coffee',
                  'note': '',
                  'walletId': 1,
                  'walletName': 'Ví tiền mặt',
                  'categoryId': 10,
                  'categoryName': 'Ăn uống',
                  'transactionTime': '2026-12-03T09:15:00',
                  'source': 'OCR',
                  'receiptImageUrl': '/api/receipts/abc123.jpg',
                },
              }),
            ),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }

        if (request.url.path == '/api/ai/transactions/confirm-batch') {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode(<String, dynamic>{
                'createdCount': 1,
                'transactions': [
                  {
                    'transactionId': 99,
                    'transactionCode': 'GD20261203-XYZ999',
                    'transactionType': 'EXPENSE',
                    'status': 'SUCCESS',
                    'amount': 79000,
                    'title': 'Highlands Coffee',
                    'note': '',
                    'description': 'Highlands Coffee',
                    'transactionTime': '2026-12-03T09:15:00',
                    'walletId': 1,
                    'walletName': 'Ví tiền mặt',
                    'categoryId': 10,
                    'categoryName': 'Ăn uống',
                    'categoryType': 'EXPENSE',
                    'receiptImageUrl': '/api/receipts/abc123.jpg',
                    'source': 'OCR',
                  },
                ],
              }),
            ),
            201,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }

        return http.Response('Not found', 404);
      });

      final client = ApiClient(
        authSession: _authenticatedSession(),
        httpClient: mockClient,
        baseUrl: 'http://localhost:8080',
      );
      final ds = ApiAiTransactionDataSource(apiClient: client);

      final nlp = await ds.parseNaturalLanguage(
        'Ăn sáng 35k ví tiền mặt, đổ xăng 60k Momo',
      );
      expect(nlp.drafts.length, 2);
      expect(nlp.drafts.first.amount, 35000);
      expect(nlp.drafts.last.walletId, 2);

      final ocr = await ds.parseReceiptBase64(
        imageBase64: 'AAAA',
        mimeType: 'image/jpeg',
        fileName: 'bill.jpg',
      );
      expect(ocr.merchantName, 'Highlands Coffee');
      expect(ocr.items.length, 2);
      expect(ocr.receiptImageUrl, '/api/receipts/abc123.jpg');

      final saved = await ds.confirmBatch([ocr.draft]);
      expect(saved.length, 1);
      expect(saved.first.source, TransactionSource.ocr);
      expect(saved.first.receiptImageUrl, '/api/receipts/abc123.jpg');
      expect(capturedPaths, [
        'POST /api/ai/transactions/parse-text',
        'POST /api/ai/transactions/parse-receipt-base64',
        'POST /api/ai/transactions/confirm-batch',
      ]);
    });

    test('propagates clear backend error when receipt is blurry', () async {
      final mockClient = MockClient((request) async {
        return http.Response.bytes(
          utf8.encode(
            jsonEncode(<String, dynamic>{
              'error': 'BAD_REQUEST',
              'message': 'Ảnh hóa đơn quá mờ, không đọc được tổng tiền.',
            }),
          ),
          400,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final client = ApiClient(
        authSession: _authenticatedSession(),
        httpClient: mockClient,
        baseUrl: 'http://localhost:8080',
      );
      final ds = ApiAiTransactionDataSource(apiClient: client);

      expect(
        () => ds.parseReceiptBase64(
          imageBase64: 'blur',
          mimeType: 'image/jpeg',
        ),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('quá mờ'),
          ),
        ),
      );
    });
  });

  group('ApiAllocationRuleDataSource', () {
    test('supports full CRUD + target-funds + logs endpoints', () async {
      final mockClient = MockClient((request) async {
        final sampleRule = <String, dynamic>{
          'ruleId': 7,
          'ruleName': 'Chia lương 20/10',
          'sourceWalletId': 1,
          'sourceWalletName': 'Ví lương',
          'isActive': true,
          'totalPercentage': 30,
          'items': [
            {
              'itemId': 1,
              'targetWalletId': 2,
              'targetWalletName': 'Quỹ Tiết Kiệm',
              'targetWalletType': 'PERSONAL',
              'targetBalance': 5000000,
              'percentage': 20,
            },
          ],
        };

        if (request.method == 'GET' && request.url.path == '/api/allocation-rules') {
          return http.Response.bytes(
            utf8.encode(jsonEncode([sampleRule])),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.method == 'GET' &&
            request.url.path == '/api/allocation-rules/target-funds') {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode([
                {
                  'walletId': 2,
                  'walletName': 'Quỹ Tiết Kiệm',
                  'walletType': 'PERSONAL',
                  'balance': 5000000,
                  'currency': 'VND',
                },
              ]),
            ),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.method == 'GET' &&
            request.url.path == '/api/allocation-rules/logs') {
          return http.Response.bytes(
            utf8.encode(
              jsonEncode([
                {
                  'logId': 1,
                  'ruleName': 'Chia lương 20/10',
                  'sourceWalletName': 'Ví lương',
                  'targetWalletName': 'Quỹ Tiết Kiệm',
                  'percentage': 20,
                  'allocatedAmount': 2000000,
                  'status': 'APPLIED',
                },
              ]),
            ),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.method == 'POST' && request.url.path == '/api/allocation-rules') {
          return http.Response.bytes(
            utf8.encode(jsonEncode(sampleRule)),
            201,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.method == 'PATCH' &&
            request.url.path == '/api/allocation-rules/7/toggle') {
          return http.Response.bytes(
            utf8.encode(jsonEncode({...sampleRule, 'isActive': false})),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.method == 'DELETE' &&
            request.url.path == '/api/allocation-rules/7') {
          return http.Response('', 200);
        }
        return http.Response('Not found', 404);
      });

      final client = ApiClient(
        authSession: _authenticatedSession(),
        httpClient: mockClient,
        baseUrl: 'http://localhost:8080',
      );
      final ds = ApiAllocationRuleDataSource(apiClient: client);

      final rules = await ds.fetchRules();
      expect(rules.single.ruleName, 'Chia lương 20/10');
      final funds = await ds.fetchTargetFunds();
      expect(funds.single.walletName, 'Quỹ Tiết Kiệm');
      final logs = await ds.fetchLogs();
      expect(logs.single.allocatedAmount, 2000000);

      final created = await ds.createRule(
        const UpsertAllocationRuleInput(
          ruleName: 'Chia lương 20/10',
          sourceWalletId: 1,
          items: [AllocationRuleItemInput(targetWalletId: 2, percentage: 20)],
        ),
      );
      expect(created.ruleId, 7);

      final toggled = await ds.toggleRule(7, false);
      expect(toggled.isActive, isFalse);

      await ds.deleteRule(7);
    });
  });

  group('Automation Widget Tests', () {
    testWidgets('AiQuickInputBar parses 2 transactions and confirms via AiReviewModal', (
      tester,
    ) async {
      final deps = AppDependencies.mock();
      var savedCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: AiQuickInputBar(
                aiDataSource: deps.aiTransactionDataSource,
                walletRepository: deps.walletRepository,
                categoryRepository: deps.categoryRepository,
                onTransactionsSaved: () => savedCount++,
                receiptPickerOverride: () async => PickedReceiptImage(
                  bytes: Uint8List.fromList([1, 2, 3, 4]),
                  mimeType: 'image/jpeg',
                  fileName: 'highlands.jpg',
                ),
              ),
            ),
          ),
        ),
      );

      await tester.enterText(
        find.byKey(const Key('ai_quick_input_field')),
        'Ăn sáng 35k ví tiền mặt, đổ xăng 60k Momo',
      );
      await tester.tap(find.byKey(const Key('ai_send_button')));
      await tester.pumpAndSettle();

      expect(find.text('Xác nhận giao dịch từ AI (2)'), findsOneWidget);
      expect(find.text('Giao dịch #1'), findsOneWidget);
      expect(find.text('Giao dịch #2'), findsOneWidget);

      await tester.tap(find.text('Xác nhận lưu (2)'));
      await tester.pumpAndSettle();

      expect(savedCount, 1);

      // Also verify Receipt OCR button opens Review Modal with Highlands Coffee
      await tester.tap(find.byKey(const Key('ai_receipt_button')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Highlands Coffee'), findsWidgets);
      expect(find.textContaining('Phin Sữa Đá'), findsOneWidget);
    });

    testWidgets('AllocationRulesPage validates total % <= 100% and creates rule', (
      tester,
    ) async {
      final deps = AppDependencies.mock();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: AllocationRulesPage(
            dataSource: deps.allocationRuleDataSource,
            walletRepository: deps.walletRepository,
            showBackButton: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Phân bổ lương hàng tháng'), findsOneWidget);

      // Open create rule sheet
      await tester.tap(find.byKey(const Key('add_allocation_rule_button')));
      await tester.pumpAndSettle();

      // Enter > 100% and confirm warning is shown
      await tester.enterText(
        find.byKey(const Key('allocation_pct_field_0')),
        '120',
      );
      await tester.pumpAndSettle();
      expect(find.text('Vượt quá 100%!'), findsOneWidget);

      // Correct to 25% and save
      await tester.enterText(
        find.byKey(const Key('allocation_rule_name_field')),
        'Quỹ dự phòng 25%',
      );
      await tester.enterText(
        find.byKey(const Key('allocation_pct_field_0')),
        '25',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('save_allocation_rule_button')));
      await tester.pumpAndSettle();

      expect(find.text('Quỹ dự phòng 25%'), findsOneWidget);

      // Switch to history tab
      await tester.tap(find.text('Lịch sử phân bổ'));
      await tester.pumpAndSettle();
      expect(find.text('Đã phân bổ'), findsWidgets);
    });

    testWidgets('Mobile AiQuickInputBar shows Camera/Gallery source sheet', (
      tester,
    ) async {
      final deps = AppDependencies.mock();

      expect(PlatformAutomationBridge.isImagePickerSupported, isTrue);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: AiQuickInputBar(
              aiDataSource: deps.aiTransactionDataSource,
              walletRepository: deps.walletRepository,
              categoryRepository: deps.categoryRepository,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('ai_receipt_button')));
      await tester.pumpAndSettle();

      expect(find.text('Quét hóa đơn bằng AI'), findsOneWidget);
      expect(find.text('Chụp ảnh hóa đơn'), findsOneWidget);
      expect(find.text('Chọn ảnh từ thư viện'), findsOneWidget);
    });
  });
}
