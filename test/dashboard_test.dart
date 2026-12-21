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
import 'package:vegham_owner/features/dashboard/bloc/dashboard_bloc.dart';
import 'package:vegham_owner/features/dashboard/repository/dashboard_repository.dart';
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
        name: 'Amina',
        email: 'amina@vegham.com',
        role: 'owner',
      ).toJson(),
    ),
  });
  return TokenStorage();
}

Map<String, dynamic> _shopJson({
  String status = 'approved',
  bool isActive = true,
  String rejectionReason = '',
}) {
  return {
    '_id': 'shop-1',
    'shopName': 'Green Valley Mart',
    'ownerName': 'Amina',
    'phone': '9876543210',
    'email': 'mart@vegham.com',
    'category': 'Vegetables & Fruits',
    'address': '12 Market Road',
    'deliveryZone': 'Kochi Central',
    'shopImage': '',
    'status': status,
    'isActive': isActive,
    'rejectionReason': rejectionReason,
  };
}

List<Map<String, dynamic>> _sampleProducts() {
  return [
    {
      '_id': 'p1',
      'name': 'Organic Tomatoes',
      'image': '',
      'category': 'Vegetables',
      'sellingPrice': 60,
      'offerPrice': 48,
      'unit': '1 kg',
      'quantity': 20,
      'description': 'Fresh farm tomatoes',
      'isAvailable': true,
    },
    {
      '_id': 'p2',
      'name': 'Red Onions',
      'image': '',
      'category': 'Vegetables',
      'sellingPrice': 45,
      'offerPrice': null,
      'unit': '1 kg',
      'quantity': 15,
      'description': '',
      'isAvailable': true,
    },
    {
      '_id': 'p3',
      'name': 'Spinach Bunch',
      'image': '',
      'category': 'Leafy Greens',
      'sellingPrice': 30,
      'offerPrice': null,
      'unit': '1 bunch',
      'quantity': 0,
      'description': '',
      'isAvailable': false,
    },
    {
      '_id': 'p4',
      'name': 'Bananas',
      'image': '',
      'category': 'Fruits',
      'sellingPrice': 55,
      'offerPrice': 50,
      'unit': '1 kg',
      'quantity': 12,
      'description': '',
      'isAvailable': true,
    },
    {
      '_id': 'p5',
      'name': 'Carrots',
      'image': '',
      'category': 'Vegetables',
      'sellingPrice': 70,
      'offerPrice': null,
      'unit': '1 kg',
      'quantity': 8,
      'description': '',
      'isAvailable': true,
    },
    {
      '_id': 'p6',
      'name': 'Older Product Excluded From Recent 5',
      'image': '',
      'category': 'Vegetables',
      'sellingPrice': 25,
      'offerPrice': null,
      'unit': '500 g',
      'quantity': 0,
      'description': '',
      'isAvailable': false,
    },
  ];
}

void main() {
  testWidgets(
    'Approved & active shop shows stats, recent 5 products, refresh, and logout',
    (WidgetTester tester) async {
      final tokenStorage = await _seedAuthenticatedOwner();
      var fetchCount = 0;

      final mockHttp = MockClient((request) async {
        if (request.url.path == '/api/shops/my-shop') {
          return http.Response(
            jsonEncode({'success': true, 'shop': _shopJson()}),
            200,
          );
        }
        if (request.url.path == '/api/products/my-products') {
          fetchCount++;
          final products = fetchCount == 1
              ? _sampleProducts()
              : [
                  {
                    '_id': 'p7',
                    'name': 'Fresh Avocados',
                    'image': '',
                    'category': 'Fruits',
                    'sellingPrice': 150,
                    'offerPrice': 120,
                    'unit': '500 g',
                    'quantity': 10,
                    'description': '',
                    'isAvailable': true,
                  },
                ];
          return http.Response(
            jsonEncode({
              'success': true,
              'count': products.length,
              'products': products,
            }),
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
      final dashboardRepository = DashboardRepository(apiClient: apiClient);

      await tester.pumpWidget(
        VeghamOwnerApp(
          tokenStorage: tokenStorage,
          apiClient: apiClient,
          authRepository: authRepository,
          dashboardRepository: dashboardRepository,
        ),
      );
      await tester.pumpAndSettle();

      // Header & status
      expect(find.text('Hello, Amina'), findsOneWidget);
      expect(find.text('Green Valley Mart'), findsWidgets);
      expect(find.text('Approved'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);

      // Statistics (6 total, 4 available, 2 unavailable)
      expect(find.text('6'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);

      // Recent 5 products (p1..p5 shown, p6 excluded)
      expect(find.text('Organic Tomatoes'), findsOneWidget);
      expect(find.text('₹48'), findsOneWidget);
      expect(find.text('₹60'), findsOneWidget);
      expect(find.text('Carrots'), findsOneWidget);
      expect(find.text('Older Product Excluded From Recent 5'), findsNothing);

      // Pull-to-refresh
      await tester.fling(
        find.byType(SingleChildScrollView),
        const Offset(0, 300),
        1000,
      );
      await tester.pumpAndSettle();

      expect(fetchCount, 2);
      expect(find.text('Fresh Avocados'), findsOneWidget);

      // Open AppDrawer and logout from drawer button
      final scaffoldState = tester.firstState<ScaffoldState>(
        find.byType(Scaffold),
      );
      scaffoldState.openDrawer();
      await tester.pumpAndSettle();

      expect(find.byType(Drawer), findsOneWidget);
      await tester.tap(
        find.descendant(of: find.byType(Drawer), matching: find.text('Logout')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Welcome back, Partner'), findsOneWidget);
      expect(await tokenStorage.getToken(), isNull);
    },
  );

  testWidgets('Pending shop shows approval-pending screen', (
    WidgetTester tester,
  ) async {
    final tokenStorage = await _seedAuthenticatedOwner();

    final mockHttp = MockClient((request) async {
      if (request.url.path == '/api/shops/my-shop') {
        return http.Response(
          jsonEncode({'success': true, 'shop': _shopJson(status: 'pending')}),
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
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Approval Pending'), findsOneWidget);
    expect(find.text('Manage Products'), findsNothing);
  });

  testWidgets('Rejected shop shows rejection reason and shop details', (
    WidgetTester tester,
  ) async {
    final tokenStorage = await _seedAuthenticatedOwner();

    final mockHttp = MockClient((request) async {
      if (request.url.path == '/api/shops/my-shop') {
        return http.Response(
          jsonEncode({
            'success': true,
            'shop': _shopJson(
              status: 'rejected',
              rejectionReason: 'Incomplete address proof',
            ),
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
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Rejected'), findsOneWidget);
    expect(find.text('Incomplete address proof'), findsWidgets);
    expect(find.text('12 Market Road'), findsOneWidget);
    expect(find.text('Kochi Central'), findsOneWidget);
    expect(find.text('Manage Products'), findsNothing);
  });

  testWidgets(
    'Inactive approved shop disables product actions & shows empty state',
    (WidgetTester tester) async {
      final tokenStorage = await _seedAuthenticatedOwner();

      final mockHttp = MockClient((request) async {
        if (request.url.path == '/api/shops/my-shop') {
          return http.Response(
            jsonEncode({
              'success': true,
              'shop': _shopJson(status: 'approved', isActive: false),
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
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Inactive'), findsOneWidget);
      expect(find.text('Shop Currently Inactive'), findsOneWidget);
      expect(find.text('Requires active shop'), findsNWidgets(2));
      expect(find.text('No products yet'), findsOneWidget);

      // Tapping disabled Manage Products should NOT navigate away from dashboard
      await tester.ensureVisible(find.text('Manage Products'));
      await tester.tap(find.text('Manage Products'));
      await tester.pumpAndSettle();
      expect(find.text('Shop Currently Inactive'), findsOneWidget);
    },
  );

  testWidgets('No shop navigates to Shop Registration', (
    WidgetTester tester,
  ) async {
    final tokenStorage = await _seedAuthenticatedOwner();

    final mockHttp = MockClient((request) async {
      if (request.url.path == '/api/shops/my-shop') {
        return http.Response(
          jsonEncode({'success': false, 'message': 'No shop found'}),
          404,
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
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Register Shop'), findsWidgets);
  });

  group('DashboardRepository & DashboardBloc shop API handling', () {
    test('deduplicates concurrent fetchMyShop calls', () async {
      final tokenStorage = await _seedAuthenticatedOwner();
      var callCount = 0;

      final mockHttp = MockClient((request) async {
        callCount++;
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return http.Response(
          jsonEncode({'success': true, 'shop': _shopJson()}),
          200,
        );
      });

      final repo = DashboardRepository(
        apiClient: ApiClient(tokenStorage: tokenStorage, httpClient: mockHttp),
      );

      final results = await Future.wait([
        repo.fetchMyShop(),
        repo.fetchMyShop(),
      ]);

      expect(callCount, 1);
      expect(results[0]?.shopName, 'Green Valley Mart');
      expect(results[1]?.shopName, 'Green Valley Mart');
    });

    test('handles 401, 403, 404, and 500 responses explicitly', () async {
      final tokenStorage = await _seedAuthenticatedOwner();
      var statusToReturn = 401;

      final mockHttp = MockClient((request) async {
        return http.Response(
          jsonEncode({'success': false, 'message': 'Error $statusToReturn'}),
          statusToReturn,
        );
      });

      final repo = DashboardRepository(
        apiClient: ApiClient(tokenStorage: tokenStorage, httpClient: mockHttp),
      );

      statusToReturn = 401;
      await expectLater(
        repo.fetchMyShop(),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401),
        ),
      );

      statusToReturn = 403;
      await expectLater(
        repo.fetchMyShop(),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 403),
        ),
      );

      statusToReturn = 404;
      expect(await repo.fetchMyShop(), isNull);

      statusToReturn = 500;
      await expectLater(
        repo.fetchMyShop(),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 500),
        ),
      );
    });

    test(
      'DashboardBloc skips duplicate DashboardLoadRequested when already loaded',
      () async {
        final tokenStorage = await _seedAuthenticatedOwner();
        var callCount = 0;

        final mockHttp = MockClient((request) async {
          if (request.url.path == '/api/shops/my-shop') {
            callCount++;
            return http.Response(
              jsonEncode({'success': true, 'shop': _shopJson()}),
              200,
            );
          }
          return http.Response(
            jsonEncode({'success': true, 'count': 0, 'products': []}),
            200,
          );
        });

        final bloc = DashboardBloc(
          dashboardRepository: DashboardRepository(
            apiClient: ApiClient(
              tokenStorage: tokenStorage,
              httpClient: mockHttp,
            ),
          ),
        );

        bloc.add(const DashboardLoadRequested());
        await Future<void>.delayed(const Duration(milliseconds: 50));
        bloc.add(const DashboardLoadRequested());
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(callCount, 1);
        await bloc.close();
      },
    );
  });
}
