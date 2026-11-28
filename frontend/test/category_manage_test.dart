import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:flutter_ng/app/di/app_dependencies.dart';
import 'package:flutter_ng/core/network/api_client.dart';
import 'package:flutter_ng/core/storage/auth_session.dart';
import 'package:flutter_ng/features/transactions/transactions.dart';

http.Response _jsonResponse(Object data, int statusCode) {
  return http.Response.bytes(
    utf8.encode(jsonEncode(data)),
    statusCode,
    headers: const {'content-type': 'application/json; charset=utf-8'},
  );
}

void main() {
  group('ApiCategoryRemoteDataSource JWT integration', () {
    test('Fetches, creates, updates, deletes categories with JWT and propagates backend errors', () async {
      final session = AuthSession.isolated();
      session.saveFromAuthResponse({
        'accessToken': 'jwt-cat-1',
        'refreshToken': 'refresh-cat-1',
        'userId': 3,
        'nickname': 'huy',
        'fullName': 'Huy',
      });

      final authHeaders = <String?>[];

      final mockHttp = MockClient((request) async {
        authHeaders.add(request.headers['Authorization']);

        if (request.method == 'GET' && request.url.path == '/api/categories') {
          expect(request.url.queryParameters['type'], 'EXPENSE');
          return _jsonResponse([
            {
              'categoryId': 1,
              'categoryName': 'Ăn uống',
              'categoryType': 'EXPENSE',
              'isDefault': true,
              'editable': false,
              'createdAt': '2026-11-01T08:00:00',
            },
            {
              'categoryId': 15,
              'categoryName': 'Cà phê',
              'categoryType': 'EXPENSE',
              'isDefault': false,
              'editable': true,
              'createdAt': '2026-11-10T09:00:00',
            },
          ], 200);
        }

        if (request.method == 'POST' && request.url.path == '/api/categories') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['categoryType'], 'EXPENSE');
          if (body['categoryName'] == 'Ăn uống') {
            return _jsonResponse({'message': 'Danh mục đã tồn tại'}, 400);
          }
          expect(body['categoryName'], 'Ăn ngoài');
          return _jsonResponse({
            'categoryId': 22,
            'categoryName': 'Ăn ngoài',
            'categoryType': 'EXPENSE',
            'isDefault': false,
            'editable': true,
          }, 201);
        }

        if (request.method == 'PUT' &&
            request.url.path == '/api/categories/22') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['categoryName'], 'Ăn tiệm');
          expect(body['categoryType'], 'EXPENSE');
          return _jsonResponse({
            'categoryId': 22,
            'categoryName': 'Ăn tiệm',
            'categoryType': 'EXPENSE',
            'isDefault': false,
            'editable': true,
          }, 200);
        }

        if (request.method == 'DELETE' &&
            request.url.path == '/api/categories/1') {
          return _jsonResponse(
            {'message': 'Không thể sửa hoặc xóa danh mục mặc định của hệ thống'},
            403,
          );
        }

        if (request.method == 'DELETE' &&
            request.url.path == '/api/categories/22') {
          return _jsonResponse({'message': 'Đã xóa danh mục thành công'}, 200);
        }

        return http.Response('Not found', 404);
      });

      final apiClient = ApiClient(
        authSession: session,
        httpClient: mockHttp,
        baseUrl: 'http://localhost:8080',
      );
      final repo = CategoryRepositoryImpl(
        remoteDataSource: ApiCategoryRemoteDataSource(apiClient: apiClient),
      );

      final list = await repo.fetchCategories(type: CategoryType.expense);
      expect(list.length, 2);
      expect(list.first.isDefault, isTrue);
      expect(list.first.editable, isFalse);
      expect(list.last.editable, isTrue);

      await expectLater(
        () => repo.createCategory(
          categoryName: 'Ăn uống',
          categoryType: CategoryType.expense,
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'status', 400)
              .having((e) => e.message, 'msg', 'Danh mục đã tồn tại'),
        ),
      );

      final created = await repo.createCategory(
        categoryName: 'Ăn ngoài',
        categoryType: CategoryType.expense,
        visualPreset: CategoryVisualPreset.food,
        description: 'Bữa ăn tại quán',
      );
      expect(created.id, 22);
      expect(created.description, 'Bữa ăn tại quán');

      final updated = await repo.updateCategory(
        categoryId: 22,
        categoryName: 'Ăn tiệm',
        categoryType: CategoryType.expense,
      );
      expect(updated.name, 'Ăn tiệm');

      await expectLater(
        () => repo.deleteCategory(1),
        throwsA(
          isA<ApiException>().having((e) => e.isForbidden, '403', isTrue),
        ),
      );

      await repo.deleteCategory(22);

      for (final header in authHeaders) {
        expect(header, 'Bearer jwt-cat-1');
      }
    });
  });

  group('CategoryManagePage UI flow', () {
    testWidgets('Lists Chi tiêu/Thu nhập, creates, edits, confirms fallback to Khác, and deletes', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(420, 912);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final dependencies = AppDependencies.mock();
      await tester.pumpWidget(
        MaterialApp(
          home: CategoryManagePage(
            repository: dependencies.categoryRepository,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Expense categories shown with count and Mặc định vs Sửa/Xóa for custom category.
      expect(find.text('Quản lý danh mục'), findsOneWidget);
      expect(find.text('Chi tiêu · 10 danh mục'), findsOneWidget);
      expect(find.text('Ăn uống'), findsOneWidget);
      expect(find.text('Mặc định'), findsWidgets);

      await tester.scrollUntilVisible(
        find.text('Cà phê'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Cà phê'), findsOneWidget);
      expect(find.text('Sửa'), findsOneWidget);
      expect(find.text('Xóa'), findsOneWidget);

      // Switch to Thu nhập tab.
      await tester.tap(find.text('Thu nhập'));
      await tester.pumpAndSettle();
      expect(find.text('Thu nhập · 3 danh mục'), findsOneWidget);
      expect(find.text('Lương'), findsOneWidget);

      // Create new expense category.
      await tester.tap(find.text('Chi tiêu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('+ Thêm danh mục'));
      await tester.pumpAndSettle();

      expect(find.text('Thêm danh mục'), findsWidgets);
      await tester.enterText(find.byType(TextField).first, 'Ăn ngoài');
      await tester.tap(find.text('Thêm danh mục').last);
      await tester.pumpAndSettle();

      expect(find.text('Chi tiêu · 11 danh mục'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Ăn ngoài'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Ăn ngoài'), findsOneWidget);

      // Edit custom category "Cà phê".
      await tester.tap(find.text('Sửa').first);
      await tester.pumpAndSettle();
      expect(find.text('Chỉnh sửa danh mục'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'Trà & Cà phê');
      await tester.tap(find.text('Lưu thay đổi'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Trà & Cà phê'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Trà & Cà phê'), findsOneWidget);

      // Delete custom category -> verifies confirmation mentions "Khác".
      await tester.tap(find.text('Xóa').first);
      await tester.pumpAndSettle();
      expect(find.text('Xóa danh mục Trà & Cà phê?'), findsOneWidget);
      expect(
        find.textContaining('được chuyển sang “Khác”, không bị xóa'),
        findsOneWidget,
      );

      await tester.tap(find.text('Xóa danh mục'));
      await tester.pumpAndSettle();

      expect(find.text('Trà & Cà phê'), findsNothing);
      expect(find.text('Chi tiêu · 10 danh mục'), findsOneWidget);
    });
  });
}
