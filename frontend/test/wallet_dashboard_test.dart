import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:flutter_ng/app/app.dart';
import 'package:flutter_ng/app/app_shell.dart';
import 'package:flutter_ng/app/di/app_dependencies.dart';
import 'package:flutter_ng/core/network/api_client.dart';
import 'package:flutter_ng/core/storage/auth_session.dart';
import 'package:flutter_ng/features/wallets/wallets.dart';

http.Response _jsonResponse(Object data, int statusCode) {
  return http.Response.bytes(
    utf8.encode(jsonEncode(data)),
    statusCode,
    headers: const {'content-type': 'application/json; charset=utf-8'},
  );
}

void main() {
  group('ApiWalletRemoteDataSource JWT integration', () {
    test('Fetches dashboard, wallets, wallet detail and performs CRUD with JWT', () async {
      final session = AuthSession.isolated();
      session.saveFromAuthResponse({
        'accessToken': 'jwt-wallet-1',
        'refreshToken': 'refresh-wallet-1',
        'userId': 7,
        'nickname': 'minh',
        'fullName': 'Minh Nguyễn',
      });

      final capturedHeaders = <String, String?>{};

      final mockHttp = MockClient((request) async {
        capturedHeaders['${request.method} ${request.url.path}'] =
            request.headers['Authorization'];

        if (request.method == 'GET' && request.url.path == '/api/dashboard') {
          return _jsonResponse({
            'totalBalance': 13900000,
            'currency': 'VND',
            'monthlyIncome': 18000000,
            'monthlyExpense': 100000,
            'wallets': [
              {
                'walletId': 1,
                'walletType': 'PERSONAL',
                'walletName': 'Ví tiền mặt',
                'balance': 1200000,
                'currency': 'VND',
                'status': 'ACTIVE',
                'createdAt': '2026-11-01T08:00:00',
              },
            ],
            'recentTransactions': [
              {
                'transactionId': 101,
                'transactionCode': 'TX-101',
                'transactionType': 'EXPENSE',
                'status': 'SUCCESS',
                'amount': 65000,
                'title': 'Ăn trưa văn phòng',
                'note': '',
                'description': 'Ăn trưa văn phòng',
                'transactionTime': '2026-11-15T12:15:00',
                'walletId': 1,
                'walletName': 'Ví tiền mặt',
                'categoryId': 2,
                'categoryName': 'Ăn uống',
                'categoryType': 'EXPENSE',
              },
            ],
          }, 200);
        }

        if (request.method == 'GET' && request.url.path == '/api/wallets') {
          return _jsonResponse({
            'totalBalance': 13900000,
            'currency': 'VND',
            'wallets': [
              {
                'walletId': 1,
                'walletType': 'PERSONAL',
                'walletName': 'Ví tiền mặt',
                'balance': 1200000,
                'currency': 'VND',
                'status': 'ACTIVE',
              },
            ],
          }, 200);
        }

        if (request.method == 'GET' && request.url.path == '/api/wallets/1') {
          expect(request.url.queryParameters['type'], 'INCOME');
          expect(request.url.queryParameters['month'], '11');
          expect(request.url.queryParameters['year'], '2026');
          return _jsonResponse({
            'wallet': {
              'walletId': 1,
              'walletType': 'PERSONAL',
              'walletName': 'Ví tiền mặt',
              'balance': 1200000,
              'currency': 'VND',
              'status': 'ACTIVE',
            },
            'monthlyIncome': 18000000,
            'monthlyExpense': 0,
            'transactions': [
              {
                'transactionId': 103,
                'transactionType': 'INCOME',
                'status': 'SUCCESS',
                'amount': 18000000,
                'title': 'Lương tháng 11',
                'transactionTime': '2026-11-10T09:00:00',
                'walletId': 1,
                'walletName': 'Ví tiền mặt',
                'categoryName': 'Lương',
                'categoryType': 'INCOME',
              },
            ],
          }, 200);
        }

        if (request.method == 'POST' && request.url.path == '/api/wallets') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['walletName'], 'Ví dự phòng');
          expect(body['initialBalance'], 500000);
          expect(body['currency'], 'VND');
          return _jsonResponse({
            'walletId': 9,
            'walletType': 'PERSONAL',
            'walletName': 'Ví dự phòng',
            'balance': 500000,
            'currency': 'VND',
            'status': 'ACTIVE',
          }, 201);
        }

        if (request.method == 'PUT' && request.url.path == '/api/wallets/9') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['walletName'], 'Ví khẩn cấp');
          return _jsonResponse({
            'walletId': 9,
            'walletType': 'PERSONAL',
            'walletName': 'Ví khẩn cấp',
            'balance': 500000,
            'currency': 'VND',
            'status': 'ACTIVE',
          }, 200);
        }

        if (request.method == 'DELETE' && request.url.path == '/api/wallets/9') {
          return _jsonResponse({'message': 'Đã xóa ví thành công'}, 200);
        }

        return http.Response('Not found', 404);
      });

      final apiClient = ApiClient(
        authSession: session,
        httpClient: mockHttp,
        baseUrl: 'http://localhost:8080',
      );
      final repo = WalletRepositoryImpl(
        remoteDataSource: ApiWalletRemoteDataSource(apiClient: apiClient),
      );

      final dashboard = await repo.fetchDashboard();
      expect(dashboard.totalBalance, 13900000);
      expect(dashboard.monthlyIncome, 18000000);
      expect(dashboard.monthlyExpense, 100000);
      expect(dashboard.wallets.length, 1);
      expect(dashboard.recentTransactions.first.title, 'Ăn trưa văn phòng');

      final walletList = await repo.fetchWallets();
      expect(walletList.wallets.first.name, 'Ví tiền mặt');

      final detail = await repo.fetchWalletDetail(
        1,
        filter: WalletTransactionFilter.income,
        month: 11,
        year: 2026,
      );
      expect(detail.monthlyIncome, 18000000);
      expect(detail.transactions.single.title, 'Lương tháng 11');

      final created = await repo.createWallet(
        walletName: 'Ví dự phòng',
        initialBalance: 500000,
        visualKind: WalletVisualKind.savings,
        description: 'Dự phòng cá nhân',
      );
      expect(created.id, 9);
      expect(created.subtitle, 'Dự phòng cá nhân');

      final updated = await repo.updateWallet(
        walletId: 9,
        walletName: 'Ví khẩn cấp',
      );
      expect(updated.name, 'Ví khẩn cấp');

      await repo.deleteWallet(9);

      for (final header in capturedHeaders.values) {
        expect(header, 'Bearer jwt-wallet-1');
      }
    });
  });

  group('Dashboard & Wallet UI flow', () {
    testWidgets('Dashboard -> Wallet list -> Create -> Detail -> Edit -> Delete', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(420, 912);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final dependencies = AppDependencies.mock();
      await tester.pumpWidget(
        MaterialApp(
          home: AppShell(
            dependencies: dependencies,
            initialIndex: 0,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // UI-01.1 Dashboard renders total balance, income/expense, wallets, recent transactions.
      expect(find.text('Tổng quan'), findsWidgets);
      expect(find.text('13.900.000 ₫'), findsOneWidget);
      expect(find.text('Tổng thu tháng'), findsOneWidget);
      expect(find.text('Tổng chi tháng'), findsOneWidget);
      expect(find.text('+18.000.000 ₫'), findsWidgets);
      expect(find.text('-100.000 ₫'), findsOneWidget);
      expect(find.text('Ví tiền mặt'), findsOneWidget);
      expect(find.text('Ăn trưa văn phòng'), findsOneWidget);

      // Open WalletListPage via "Quản lý Ví".
      await tester.tap(find.text('Quản lý Ví'));
      await tester.pumpAndSettle();
      expect(find.text('Ví cá nhân'), findsOneWidget);
      expect(find.text('Ví tiết kiệm'), findsOneWidget);
      expect(find.text('Ví Vietcombank'), findsOneWidget);

      // Open Create Wallet (UI-02.3).
      await tester.tap(find.text('+ Tạo Ví'));
      await tester.pumpAndSettle();
      expect(find.text('Tạo Ví'), findsWidgets);

      await tester.enterText(find.byType(TextField).first, 'Ví dự phòng');
      await tester.enterText(find.byType(TextField).last, '500000');
      await tester.tap(find.text('Tạo Ví').last);
      await tester.pumpAndSettle();

      expect(find.text('Ví dự phòng'), findsOneWidget);
      expect(find.text('14.400.000 ₫'), findsOneWidget);

      // Open Detail of Ví tiền mặt (UI-02.2) and filter by Thu nhập.
      await tester.tap(find.text('Ví tiền mặt'));
      await tester.pumpAndSettle();
      expect(find.text('Chi tiết Ví'), findsOneWidget);
      expect(find.text('Ăn trưa văn phòng'), findsOneWidget);
      expect(find.text('Lương tháng 11'), findsOneWidget);

      await tester.tap(find.text('Thu nhập'));
      await tester.pumpAndSettle();
      expect(find.text('Lương tháng 11'), findsOneWidget);
      expect(find.text('Ăn trưa văn phòng'), findsNothing);

      // Edit & Delete Ví tiền mặt (UI-02.4 & UI-02.5).
      await tester.tap(find.text('Sửa Ví').first);
      await tester.pumpAndSettle();
      expect(find.text('Xóa Ví'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Xóa Ví'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Xóa Ví'));
      await tester.pumpAndSettle();
      expect(find.text('Xóa Ví này?'), findsOneWidget);

      await tester.tap(find.text('Xóa Ví').last);
      await tester.pumpAndSettle();

      // Returned to WalletListPage without Ví tiền mặt.
      expect(find.text('Ví cá nhân'), findsOneWidget);
      expect(find.text('Ví tiền mặt'), findsNothing);
    });

    testWidgets('KeepooApp in mock mode still opens Budgets tab for existing flow', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(420, 912);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        KeepooApp(
          dependencies: AppDependencies.mock(),
          useDevicePreview: false,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('5.350.000 ₫'), findsOneWidget);
    });
  });
}
