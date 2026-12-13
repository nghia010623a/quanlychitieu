import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:flutter_ng/core/network/api_client.dart';
import 'package:flutter_ng/core/storage/auth_session.dart';
import 'package:flutter_ng/core/theme/app_theme.dart';
import 'package:flutter_ng/features/admin/data/admin_repository.dart';
import 'package:flutter_ng/features/admin/presentation/admin_dashboard_page.dart';
import 'package:flutter_ng/features/auth/data/datasources/AuthAPI.dart';
import 'package:flutter_ng/features/auth/data/repositories/AuthRepo.dart';

http.Response _json(Object data, [int status = 200]) {
  return http.Response.bytes(
    utf8.encode(jsonEncode(data)),
    status,
    headers: const {'content-type': 'application/json; charset=utf-8'},
  );
}

void main() {
  late AuthSession session;
  late ApiClient apiClient;
  late AdminRepository adminRepo;
  late AuthRepo authRepo;
  late List<String> apiCalls;

  setUp(() {
    apiCalls = [];
    session = AuthSession.isolated();
    session.saveFromAuthResponse({
      'accessToken': 'jwt-admin-1',
      'refreshToken': 'refresh-admin-1',
      'userId': 1,
      'nickname': 'admin',
      'fullName': 'Quản trị viên',
      'role': 'ADMIN',
    });

    final mockClient = MockClient((request) async {
      apiCalls.add('${request.method} ${request.url.path}');
      final path = request.url.path;

      if (request.method == 'GET' && path == '/api/admin/overview') {
        return _json({
          'users': 12,
          'activeUsers': 10,
          'lockedUsers': 1,
          'disabledUsers': 1,
          'adminUsers': 2,
          'categories': 18,
          'transactions': 140,
          'activeTransactions': 132,
          'totalIncome': 25000000,
          'totalExpense': 12500000,
          'thisMonthIncome': 6000000,
          'thisMonthExpense': 2500000,
          'groups': 4,
          'activeGroups': 3,
          'pendingWithdrawals': 1,
          'pendingWithdrawalAmount': 1500000,
          'monthlySeries': [
            {'month': '2026-11', 'income': 4000000, 'expense': 2000000},
            {'month': '2026-12', 'income': 6000000, 'expense': 2500000},
          ],
          'recentTransactions': [
            {
              'id': 501,
              'code': 'GD-501',
              'type': 'EXPENSE',
              'amount': 85000,
              'description': 'Bún chả trưa',
              'status': 'SUCCESS',
              'time': '2026-12-13T12:15:00',
              'owner': 'nguyenvana',
              'ownerFullName': 'Nguyễn Văn A',
              'source': 'MANUAL',
              'category': 'Ăn uống',
              'sourceWallet': 'Ví tiền mặt',
              'destinationWallet': '',
              'receiptImageUrl': '',
            },
          ],
        });
      }

      if (request.method == 'GET' && path == '/api/admin/users') {
        return _json({
          'totalUsers': 12,
          'activeUsers': 10,
          'lockedUsers': 1,
          'disabledUsers': 1,
          'adminUsers': 2,
          'page': 0,
          'size': 20,
          'totalPages': 1,
          'users': [
            {
              'userId': 2,
              'nickname': 'nguyenvana',
              'fullName': 'Nguyễn Văn A',
              'email': 'a@keepoo.vn',
              'phone': '0901234567',
              'status': 'ACTIVE',
              'role': 'USER',
              'createdAt': '2026-11-01T08:00:00',
            },
          ],
        });
      }

      if (request.method == 'GET' && path == '/api/admin/users/2') {
        return _json({
          'userId': 2,
          'nickname': 'nguyenvana',
          'fullName': 'Nguyễn Văn A',
          'email': 'a@keepoo.vn',
          'phone': '0901234567',
          'status': 'ACTIVE',
          'role': 'USER',
          'createdAt': '2026-11-01T08:00:00',
          'updatedAt': '2026-12-12T10:00:00',
          'activeSessions': 2,
          'transactionCount': 14,
          'totalBalance': 4500000,
          'wallets': [
            {
              'walletId': 10,
              'walletName': 'Ví tiền mặt',
              'walletType': 'PERSONAL',
              'balance': 4500000,
              'currency': 'VND',
              'status': 'ACTIVE',
            },
          ],
          'recentTransactions': [
            {
              'transactionId': 501,
              'transactionCode': 'GD-501',
              'transactionType': 'EXPENSE',
              'status': 'SUCCESS',
              'amount': 85000,
              'description': 'Bún chả trưa',
              'categoryName': 'Ăn uống',
              'transactionTime': '2026-12-13T12:15:00',
            },
          ],
        });
      }

      if (request.method == 'GET' && path == '/api/admin/transactions') {
        return _json({
          'page': 0,
          'size': 20,
          'totalElements': 1,
          'totalPages': 1,
          'items': [
            {
              'id': 501,
              'code': 'GD-501',
              'type': 'EXPENSE',
              'amount': 85000,
              'description': 'Bún chả trưa',
              'status': 'SUCCESS',
              'time': '2026-12-13T12:15:00',
              'owner': 'nguyenvana',
              'ownerFullName': 'Nguyễn Văn A',
              'source': 'OCR',
              'category': 'Ăn uống',
              'sourceWallet': 'Ví tiền mặt',
              'destinationWallet': '',
              'receiptImageUrl': '',
            },
          ],
        });
      }

      if (request.method == 'GET' && path == '/api/admin/group-withdrawals') {
        return _json([
          {
            'withdrawalId': 21,
            'groupId': 7,
            'groupName': 'Du lịch Đà Lạt',
            'groupBalance': 3500000,
            'requestedByNickname': 'nguyenvana',
            'requestedByFullName': 'Nguyễn Văn A',
            'processedByNickname': '',
            'processedAt': '',
            'amount': 1500000,
            'bankName': 'Vietcombank',
            'accountNumber': '0123456789',
            'accountName': 'NGUYEN VAN A',
            'status': 'PENDING',
            'note': 'Đặt phòng khách sạn',
            'adminNote': '',
            'createdAt': '2026-12-13T09:00:00',
          },
        ]);
      }

      if (request.method == 'PATCH' &&
          path == '/api/admin/group-withdrawals/21') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['approved'], true);
        expect(body['note'], 'FT-9988');
        return _json({
          'withdrawalId': 21,
          'groupId': 7,
          'groupName': 'Du lịch Đà Lạt',
          'groupBalance': 2000000,
          'requestedByNickname': 'nguyenvana',
          'requestedByFullName': 'Nguyễn Văn A',
          'processedByNickname': 'admin',
          'processedAt': '2026-12-13T15:00:00',
          'amount': 1500000,
          'bankName': 'Vietcombank',
          'accountNumber': '0123456789',
          'accountName': 'NGUYEN VAN A',
          'status': 'APPROVED',
          'note': 'Đặt phòng khách sạn',
          'adminNote': 'FT-9988',
          'createdAt': '2026-12-13T09:00:00',
        });
      }

      if (request.method == 'GET' && path == '/api/admin/groups') {
        return _json([
          {
            'groupId': 7,
            'groupName': 'Du lịch Đà Lạt',
            'purpose': 'Quỹ đi chơi cuối năm',
            'status': 'ACTIVE',
            'ownerNickname': 'nguyenvana',
            'ownerFullName': 'Nguyễn Văn A',
            'memberCount': 5,
            'balance': 3500000,
            'currency': 'VND',
            'createdAt': '2026-11-10T10:00:00',
          },
        ]);
      }

      if (request.method == 'GET' && path == '/api/admin/categories') {
        return _json([
          {
            'id': 1,
            'name': 'Ăn uống',
            'type': 'EXPENSE',
            'isDefault': true,
            'owner': 'Hệ thống',
            'usageCount': 48,
            'createdAt': '2026-10-01T00:00:00',
          },
        ]);
      }

      if (request.method == 'GET' && path == '/api/admin/reports') {
        return _json({
          'from': '2026-12-01',
          'to': '2026-12-31',
          'transactions': 18,
          'income': 6000000,
          'expense': 2500000,
          'net': 3500000,
          'incomeCount': 3,
          'expenseCount': 15,
          'series': [
            {'month': '2026-12', 'income': 6000000, 'expense': 2500000},
          ],
          'topExpenseCategories': [
            {'categoryName': 'Ăn uống', 'amount': 1800000, 'count': 10},
          ],
          'topIncomeCategories': [
            {'categoryName': 'Lương', 'amount': 6000000, 'count': 3},
          ],
          'sourceBreakdown': [
            {'source': 'OCR', 'amount': 1200000, 'count': 6},
          ],
        });
      }

      return _json({'message': 'Not found: $path'}, 404);
    });

    apiClient = ApiClient(
      authSession: session,
      httpClient: mockClient,
      baseUrl: 'http://localhost:8080',
    );
    adminRepo = AdminRepository(apiClient: apiClient);
    authRepo = AuthRepo(
      api: AuthAPI(apiClient: apiClient),
      authSession: session,
    );
  });

  testWidgets('Desktop AdminDashboardPage renders all sections & actions', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AdminDashboardPage(repository: adminRepo, authRepo: authRepo),
      ),
    );
    await tester.pumpAndSettle();

    // Overview section
    expect(find.text('Keepoo Admin'), findsOneWidget);
    expect(find.text('Tổng quan vận hành'), findsOneWidget);
    expect(find.text('1 yêu cầu rút quỹ chờ duyệt'), findsOneWidget);
    expect(find.text('25.000.000 ₫'), findsOneWidget);
    expect(find.text('Bún chả trưa'), findsOneWidget);

    // Navigate to Users & inspect user detail dialog
    await tester.tap(find.text('Người dùng'));
    await tester.pumpAndSettle();
    expect(find.text('Quản lý người dùng'), findsOneWidget);
    expect(find.text('Nguyễn Văn A'), findsOneWidget);

    await tester.tap(find.text('Nguyễn Văn A'));
    await tester.pumpAndSettle();
    expect(find.text('2 phiên hoạt động'), findsOneWidget);
    expect(find.text('4.500.000 ₫'), findsWidgets);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    // Navigate to Withdrawals & approve with adminNote
    await tester.tap(find.text('Rút quỹ'));
    await tester.pumpAndSettle();
    expect(find.text('Duyệt rút quỹ nhóm'), findsOneWidget);
    expect(find.text('Du lịch Đà Lạt'), findsOneWidget);
    expect(find.text('1.500.000 ₫'), findsNWidgets(2));
    expect(
      find.text('Vietcombank · 0123456789 · NGUYEN VAN A'),
      findsOneWidget,
    );

    await tester.tap(find.text('Đã chuyển & duyệt'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'FT-9988');
    await tester.tap(find.text('Đã chuyển & duyệt').last);
    await tester.pumpAndSettle();
    expect(apiCalls, contains('PATCH /api/admin/group-withdrawals/21'));

    // Navigate to Groups
    await tester.tap(find.text('Quỹ nhóm'));
    await tester.pumpAndSettle();
    expect(find.text('Quản lý quỹ nhóm'), findsOneWidget);
    expect(find.text('5 thành viên'), findsOneWidget);

    // Navigate to Categories
    await tester.tap(find.text('Danh mục'));
    await tester.pumpAndSettle();
    expect(find.text('Quản lý danh mục'), findsOneWidget);
    expect(find.text('48 giao dịch'), findsOneWidget);

    // Navigate to Reports
    await tester.tap(find.text('Báo cáo'));
    await tester.pumpAndSettle();
    expect(find.text('Báo cáo & Phân tích tài chính'), findsOneWidget);
    expect(find.text('Top danh mục chi tiêu'), findsOneWidget);
    expect(find.text('Quét hóa đơn'), findsOneWidget);
  });

  testWidgets('Mobile AdminDashboardPage renders bottom nav & More sheet', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(420, 912);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AdminDashboardPage(repository: adminRepo, authRepo: authRepo),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    await tester.tap(find.text('Khác'));
    await tester.pumpAndSettle();
    expect(find.text('Quỹ nhóm'), findsOneWidget);
    expect(find.text('Danh mục'), findsOneWidget);
    expect(find.text('Báo cáo'), findsOneWidget);

    await tester.tap(find.text('Báo cáo'));
    await tester.pumpAndSettle();
    expect(find.text('Báo cáo & Phân tích tài chính'), findsOneWidget);
  });
}
