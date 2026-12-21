import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vegham_owner/core/network/api_client.dart';
import 'package:vegham_owner/core/network/api_exception.dart';
import 'package:vegham_owner/core/storage/token_storage.dart';
import 'package:vegham_owner/features/auth/models/auth_user.dart';
import 'package:vegham_owner/features/auth/repository/auth_repository.dart';
import 'package:vegham_owner/main.dart';

String _createJwt({
  required String id,
  required String role,
  required int expSeconds,
}) {
  final header = base64Url.encode(utf8.encode(jsonEncode({'alg': 'HS256'})));
  final payload = base64Url.encode(
    utf8.encode(jsonEncode({'id': id, 'role': role, 'exp': expSeconds})),
  );
  return '$header.$payload.signature';
}

void main() {
  group('AuthRepository', () {
    test('login succeeds for owner and persists token and user', () async {
      SharedPreferences.setMockInitialValues({});
      final tokenStorage = TokenStorage();
      final jwt = _createJwt(
        id: 'owner-1',
        role: 'owner',
        expSeconds:
            DateTime.now()
                .add(const Duration(days: 7))
                .millisecondsSinceEpoch ~/
            1000,
      );

      final mockHttp = MockClient((request) async {
        expect(request.url.path, '/api/auth/login');
        expect(request.method, 'POST');
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Login successful',
            'token': jwt,
            'user': {
              'id': 'owner-1',
              'name': 'Fresh Mart Owner',
              'email': 'owner@vegham.com',
              'role': 'owner',
            },
          }),
          200,
        );
      });

      final repo = AuthRepository(
        apiClient: ApiClient(tokenStorage: tokenStorage, httpClient: mockHttp),
        tokenStorage: tokenStorage,
      );

      final user = await repo.login(
        email: 'owner@vegham.com',
        password: 'password123',
      );

      expect(user.id, 'owner-1');
      expect(user.role, 'owner');
      expect(await tokenStorage.getToken(), jwt);
      expect(await tokenStorage.getUserJson(), isNotNull);
    });

    test('login rejects admin account and clears session', () async {
      SharedPreferences.setMockInitialValues({});
      final tokenStorage = TokenStorage();
      final jwt = _createJwt(
        id: 'admin-1',
        role: 'admin',
        expSeconds:
            DateTime.now()
                .add(const Duration(days: 7))
                .millisecondsSinceEpoch ~/
            1000,
      );

      final mockHttp = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Login successful',
            'token': jwt,
            'user': {
              'id': 'admin-1',
              'name': 'Admin User',
              'email': 'admin@vegham.com',
              'role': 'admin',
            },
          }),
          200,
        );
      });

      final repo = AuthRepository(
        apiClient: ApiClient(tokenStorage: tokenStorage, httpClient: mockHttp),
        tokenStorage: tokenStorage,
      );

      await expectLater(
        repo.login(email: 'admin@vegham.com', password: 'password123'),
        throwsA(isA<ApiException>()),
      );
      expect(await tokenStorage.getToken(), isNull);
      expect(await tokenStorage.getUserJson(), isNull);
    });

    test('register returns message without persisting token', () async {
      SharedPreferences.setMockInitialValues({});
      final tokenStorage = TokenStorage();
      final jwt = _createJwt(
        id: 'owner-2',
        role: 'owner',
        expSeconds:
            DateTime.now()
                .add(const Duration(days: 7))
                .millisecondsSinceEpoch ~/
            1000,
      );

      final mockHttp = MockClient((request) async {
        expect(request.url.path, '/api/auth/register');
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Owner registered successfully',
            'token': jwt,
            'user': {
              'id': 'owner-2',
              'name': 'New Owner',
              'email': 'new@vegham.com',
              'role': 'owner',
            },
          }),
          201,
        );
      });

      final repo = AuthRepository(
        apiClient: ApiClient(tokenStorage: tokenStorage, httpClient: mockHttp),
        tokenStorage: tokenStorage,
      );

      final msg = await repo.register(
        name: 'New Owner',
        email: 'new@vegham.com',
        password: 'password123',
      );

      expect(msg, 'Owner registered successfully');
      expect(await tokenStorage.getToken(), isNull);
    });

    test(
      'checkSession restores valid owner and clears expired/admin tokens',
      () async {
        SharedPreferences.setMockInitialValues({});
        final tokenStorage = TokenStorage();
        final repo = AuthRepository(
          apiClient: ApiClient(tokenStorage: tokenStorage),
          tokenStorage: tokenStorage,
        );

        // Valid owner session
        final validJwt = _createJwt(
          id: 'owner-1',
          role: 'owner',
          expSeconds:
              DateTime.now()
                  .add(const Duration(hours: 2))
                  .millisecondsSinceEpoch ~/
              1000,
        );
        await tokenStorage.saveToken(validJwt);
        await tokenStorage.saveUserJson(
          jsonEncode(
            const AuthUser(
              id: 'owner-1',
              name: 'Owner One',
              email: 'owner@vegham.com',
              role: 'owner',
            ).toJson(),
          ),
        );
        final restored = await repo.checkSession();
        expect(restored, isNotNull);
        expect(restored!.email, 'owner@vegham.com');

        // Expired token
        final expiredJwt = _createJwt(
          id: 'owner-1',
          role: 'owner',
          expSeconds:
              DateTime.now()
                  .subtract(const Duration(hours: 1))
                  .millisecondsSinceEpoch ~/
              1000,
        );
        await tokenStorage.saveToken(expiredJwt);
        expect(await repo.checkSession(), isNull);
        expect(await tokenStorage.getToken(), isNull);

        // Admin token
        final adminJwt = _createJwt(
          id: 'admin-1',
          role: 'admin',
          expSeconds:
              DateTime.now()
                  .add(const Duration(hours: 2))
                  .millisecondsSinceEpoch ~/
              1000,
        );
        await tokenStorage.saveToken(adminJwt);
        expect(await repo.checkSession(), isNull);
        expect(await tokenStorage.getToken(), isNull);
      },
    );
  });

  group('VeghamOwnerApp Auth Flow', () {
    testWidgets(
      'first-launch user sees onboarding slides and navigates to login',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        final tokenStorage = TokenStorage();
        final mockHttp = MockClient(
          (request) async => http.Response(jsonEncode({'message': 'ok'}), 200),
        );
        final apiClient = ApiClient(
          tokenStorage: tokenStorage,
          httpClient: mockHttp,
        );
        final authRepository = AuthRepository(
          apiClient: apiClient,
          tokenStorage: tokenStorage,
        );

        await tester.pumpWidget(
          VeghamOwnerApp(
            tokenStorage: tokenStorage,
            apiClient: apiClient,
            authRepository: authRepository,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Grow Your Local Grocery Store'), findsOneWidget);
        expect(find.text('Skip'), findsOneWidget);

        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        expect(find.text('Smart Inventory Control'), findsOneWidget);

        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        expect(find.text('Manage Everything in One Place'), findsOneWidget);

        await tester.tap(find.text('Get Started'));
        await tester.pumpAndSettle();

        expect(find.text('Welcome back, Partner'), findsOneWidget);
        expect(await tokenStorage.isOnboardingSeen(), isTrue);
      },
    );

    testWidgets('unauthenticated user can register and login, then logout', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'vegham_owner_onboarding_seen': true,
      });
      final tokenStorage = TokenStorage();
      final jwt = _createJwt(
        id: 'owner-1',
        role: 'owner',
        expSeconds:
            DateTime.now()
                .add(const Duration(days: 7))
                .millisecondsSinceEpoch ~/
            1000,
      );

      final mockHttp = MockClient((request) async {
        if (request.url.path == '/api/auth/register') {
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'Owner registered successfully',
            }),
            201,
          );
        }
        if (request.url.path == '/api/auth/login') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          if (body['password'] == 'wrongpass') {
            return http.Response(
              jsonEncode({
                'success': false,
                'message': 'Invalid email or password',
              }),
              401,
            );
          }
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'Login successful',
              'token': jwt,
              'user': {
                'id': 'owner-1',
                'name': 'Owner One',
                'email': 'owner@vegham.com',
                'role': 'owner',
              },
            }),
            200,
          );
        }
        if (request.url.path == '/api/shops/my-shop') {
          return http.Response(
            jsonEncode({
              'success': true,
              'shop': {
                '_id': 'shop-1',
                'shopName': 'Green Valley Mart',
                'ownerName': 'Owner One',
                'phone': '9876543210',
                'email': 'owner@vegham.com',
                'category': 'Vegetables',
                'address': '12 Market Road',
                'deliveryZone': 'Central',
                'status': 'approved',
                'isActive': true,
                'rejectionReason': '',
              },
            }),
            200,
          );
        }
        if (request.url.path == '/api/products/my-products') {
          return http.Response(
            jsonEncode({'success': true, 'count': 0, 'products': []}),
            200,
          );
        }
        return http.Response(jsonEncode({'message': 'Not found'}), 404);
      });

      final apiClient = ApiClient(
        tokenStorage: tokenStorage,
        httpClient: mockHttp,
      );
      final authRepository = AuthRepository(
        apiClient: apiClient,
        tokenStorage: tokenStorage,
      );

      await tester.pumpWidget(
        VeghamOwnerApp(
          tokenStorage: tokenStorage,
          apiClient: apiClient,
          authRepository: authRepository,
        ),
      );
      await tester.pumpAndSettle();

      // Starts on login screen
      expect(find.text('Welcome back, Partner'), findsOneWidget);

      // Navigate to register
      await tester.ensureVisible(find.text('Register'));
      await tester.tap(find.text('Register'));
      await tester.pumpAndSettle();
      expect(find.text('Create Owner Account'), findsOneWidget);

      // Fill registration form and submit
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter your full name'),
        'Owner One',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'owner@veghamshop.com'),
        'owner@vegham.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Create a strong password'),
        'password123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Re-enter your password'),
        'password123',
      );

      await tester.ensureVisible(find.text('Create Account'));
      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();

      // Navigates back to login with success feedback
      expect(find.text('Welcome back, Partner'), findsOneWidget);
      expect(find.text('Owner registered successfully'), findsOneWidget);

      // Test invalid login
      await tester.enterText(
        find.widgetWithText(TextFormField, 'owner@veghamshop.com'),
        'owner@vegham.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter your password'),
        'wrongpass',
      );
      await tester.ensureVisible(find.text('Login'));
      await tester.tap(find.text('Login'));
      await tester.pumpAndSettle();
      expect(find.text('Invalid email or password'), findsOneWidget);

      // Test valid login
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter your password'),
        'password123',
      );
      await tester.ensureVisible(find.text('Login'));
      await tester.tap(find.text('Login'));
      await tester.pumpAndSettle();

      // Redirected to dashboard
      expect(find.text('Hello, Owner One'), findsOneWidget);
      expect(await tokenStorage.getToken(), jwt);

      // Logout from dashboard
      await tester.tap(find.byTooltip('Logout').first);
      await tester.pumpAndSettle();

      // Redirected to login and session cleared
      expect(find.text('Welcome back, Partner'), findsOneWidget);
      expect(await tokenStorage.getToken(), isNull);
    });

    testWidgets('app startup restores valid owner session to dashboard', (
      WidgetTester tester,
    ) async {
      final validJwt = _createJwt(
        id: 'owner-1',
        role: 'owner',
        expSeconds:
            DateTime.now()
                .add(const Duration(days: 7))
                .millisecondsSinceEpoch ~/
            1000,
      );
      SharedPreferences.setMockInitialValues({
        'vegham_owner_jwt_token': validJwt,
        'vegham_owner_user': jsonEncode(
          const AuthUser(
            id: 'owner-1',
            name: 'Owner One',
            email: 'owner@vegham.com',
            role: 'owner',
          ).toJson(),
        ),
      });

      final mockHttp = MockClient((request) async {
        if (request.url.path == '/api/shops/my-shop') {
          return http.Response(
            jsonEncode({
              'success': true,
              'shop': {
                '_id': 'shop-1',
                'shopName': 'Green Valley Mart',
                'ownerName': 'Owner One',
                'phone': '9876543210',
                'email': 'owner@vegham.com',
                'category': 'Vegetables',
                'address': '12 Market Road',
                'deliveryZone': 'Central',
                'status': 'approved',
                'isActive': true,
                'rejectionReason': '',
              },
            }),
            200,
          );
        }
        if (request.url.path == '/api/products/my-products') {
          return http.Response(
            jsonEncode({'success': true, 'count': 0, 'products': []}),
            200,
          );
        }
        return http.Response(jsonEncode({'message': 'Not found'}), 404);
      });

      final tokenStorage = TokenStorage();
      final apiClient = ApiClient(
        tokenStorage: tokenStorage,
        httpClient: mockHttp,
      );
      final authRepository = AuthRepository(
        apiClient: apiClient,
        tokenStorage: tokenStorage,
      );

      await tester.pumpWidget(
        VeghamOwnerApp(
          tokenStorage: tokenStorage,
          apiClient: apiClient,
          authRepository: authRepository,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Hello, Owner One'), findsOneWidget);
    });
  });
}
