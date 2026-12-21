import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vegham_owner/core/network/api_client.dart';
import 'package:vegham_owner/core/storage/token_storage.dart';
import 'package:vegham_owner/features/auth/models/auth_user.dart';
import 'package:vegham_owner/features/auth/repository/auth_repository.dart';
import 'package:vegham_owner/features/dashboard/repository/dashboard_repository.dart';
import 'package:vegham_owner/features/shop/repository/shop_repository.dart';
import 'package:vegham_owner/main.dart';

String _createOwnerJwt() {
  final header = base64Url.encode(utf8.encode(jsonEncode({'alg': 'HS256'})));
  final expSeconds =
      DateTime.now().add(const Duration(days: 7)).millisecondsSinceEpoch ~/
      1000;
  final payload = base64Url.encode(
    utf8.encode(
      jsonEncode({'id': 'owner-1', 'role': 'owner', 'exp': expSeconds}),
    ),
  );
  return '$header.$payload.signature';
}

Future<TokenStorage> _seedAuthenticatedOwner() async {
  SharedPreferences.setMockInitialValues({
    'vegham_owner_jwt_token': _createOwnerJwt(),
    'vegham_owner_user': jsonEncode(
      const AuthUser(
        id: 'owner-1',
        name: 'John',
        email: 'john@vegham.com',
        role: 'owner',
      ).toJson(),
    ),
  });
  return TokenStorage();
}

void main() {
  testWidgets(
    'Owner without shop registers shop and sees pending ShopStatusScreen',
    (WidgetTester tester) async {
      final tokenStorage = await _seedAuthenticatedOwner();
      Map<String, dynamic>? registeredShop;

      final mockHttp = MockClient((request) async {
        if (request.url.path == '/api/shops/my-shop' &&
            request.method == 'GET') {
          if (registeredShop == null) {
            return http.Response(
              jsonEncode({
                'success': false,
                'message': 'No shop found for this account',
              }),
              404,
            );
          }
          return http.Response(
            jsonEncode({'success': true, 'shop': registeredShop}),
            200,
          );
        }
        if (request.url.path == '/api/shops' && request.method == 'POST') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['shopName'], 'Fresh Mart');
          expect(body['ownerName'], 'John');
          expect(body['phone'], '9876543210');
          expect(body['category'], 'Grocery');
          expect(body['address'], 'Vaikom, Kerala');
          expect(body['deliveryZone'], 'Vaikom');

          registeredShop = {
            '_id': 'shop-101',
            ...body,
            'status': 'pending',
            'isActive': true,
            'rejectionReason': '',
          };

          return http.Response(
            jsonEncode({
              'success': true,
              'message':
                  'Shop registered successfully. Waiting for admin approval.',
              'shop': registeredShop,
            }),
            201,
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

      await tester.pumpWidget(
        VeghamOwnerApp(
          tokenStorage: tokenStorage,
          apiClient: apiClient,
          authRepository: AuthRepository(
            apiClient: apiClient,
            tokenStorage: tokenStorage,
          ),
          dashboardRepository: DashboardRepository(apiClient: apiClient),
          shopRepository: ShopRepository(apiClient: apiClient),
        ),
      );
      await tester.pumpAndSettle();

      // Redirected to Shop Registration
      expect(find.text('Register Shop'), findsWidgets);

      // Fill registration form
      await tester.enterText(
        find.widgetWithText(TextFormField, 'e.g. Fresh Mart'),
        'Fresh Mart',
      );

      // Select Category dropdown
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Grocery').last);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'e.g. 9876543210'),
        '9876543210',
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Street, locality, city, state'),
        'Vaikom, Kerala',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'e.g. Vaikom'),
        'Vaikom',
      );

      final submitButton = find.widgetWithText(ElevatedButton, 'Register Shop');
      await tester.ensureVisible(submitButton);
      await tester.pumpAndSettle();
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      // Navigated to ShopStatusScreen with pending state
      expect(find.text('Shop Status'), findsOneWidget);
      expect(find.text('Awaiting Admin Approval'), findsOneWidget);
      expect(find.text('Pending Approval'), findsOneWidget);
      expect(find.text('Fresh Mart'), findsOneWidget);
    },
  );

  testWidgets('ShopStatusScreen displays rejected reason & inactive state', (
    WidgetTester tester,
  ) async {
    final tokenStorage = await _seedAuthenticatedOwner();

    final mockHttp = MockClient((request) async {
      if (request.url.path == '/api/shops/my-shop') {
        return http.Response(
          jsonEncode({
            'success': true,
            'shop': {
              '_id': 'shop-101',
              'shopName': 'Fresh Mart',
              'ownerName': 'John',
              'phone': '9876543210',
              'category': 'Grocery',
              'address': 'Vaikom, Kerala',
              'deliveryZone': 'Vaikom',
              'status': 'rejected',
              'isActive': false,
              'rejectionReason': 'Invalid trade license',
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

    await tester.pumpWidget(
      VeghamOwnerApp(
        tokenStorage: tokenStorage,
        apiClient: apiClient,
        authRepository: AuthRepository(
          apiClient: apiClient,
          tokenStorage: tokenStorage,
        ),
        dashboardRepository: DashboardRepository(apiClient: apiClient),
        shopRepository: ShopRepository(apiClient: apiClient),
      ),
    );
    await tester.pumpAndSettle();

    // Open drawer and navigate to Shop Status
    final scaffoldState = tester.firstState<ScaffoldState>(
      find.byType(Scaffold),
    );
    scaffoldState.openDrawer();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Shop Status'));
    await tester.pumpAndSettle();

    expect(find.text('Shop Registration Rejected'), findsOneWidget);
    expect(find.text('Invalid trade license'), findsOneWidget);
    expect(find.text('Inactive'), findsOneWidget);
  });
}
