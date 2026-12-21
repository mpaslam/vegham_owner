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
import 'package:vegham_owner/features/products/repository/product_repository.dart';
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
    'rejectionReason': '',
  };
}

List<Map<String, dynamic>> _initialProductsJson() {
  return [
    {
      '_id': 'p1',
      'shop': 'shop-1',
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
      'shop': 'shop-1',
      'name': 'Sweet Mangoes',
      'image': '',
      'category': 'Fruits',
      'sellingPrice': 120,
      'offerPrice': null,
      'unit': '1 kg',
      'quantity': 0,
      'description': 'Alphonso mangoes',
      'isAvailable': false,
    },
  ];
}

void main() {
  testWidgets(
    'Load, search/filter, add, edit, toggle availability, and delete products',
    (WidgetTester tester) async {
      final tokenStorage = await _seedAuthenticatedOwner();
      final products = _initialProductsJson();

      final mockHttp = MockClient((request) async {
        if (request.url.path == '/api/shops/my-shop') {
          return http.Response(
            jsonEncode({'success': true, 'shop': _shopJson()}),
            200,
          );
        }
        if (request.url.path == '/api/products/my-products' &&
            request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'success': true,
              'count': products.length,
              'products': products,
            }),
            200,
          );
        }
        if (request.url.path == '/api/products' && request.method == 'POST') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final created = {'_id': 'p3', 'shop': 'shop-1', ...body};
          products.insert(0, created);
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'Product created successfully',
              'product': created,
            }),
            201,
          );
        }
        if (request.url.path == '/api/products/p1' &&
            request.method == 'PATCH') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final index = products.indexWhere((p) => p['_id'] == 'p1');
          products[index] = {...products[index], ...body};
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'Product updated successfully',
              'product': products[index],
            }),
            200,
          );
        }
        if (request.url.path == '/api/products/p2' &&
            request.method == 'DELETE') {
          products.removeWhere((p) => p['_id'] == 'p2');
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'Product deleted successfully',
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

      await tester.pumpWidget(
        VeghamOwnerApp(
          tokenStorage: tokenStorage,
          apiClient: apiClient,
          authRepository: AuthRepository(
            apiClient: apiClient,
            tokenStorage: tokenStorage,
          ),
          dashboardRepository: DashboardRepository(apiClient: apiClient),
          productRepository: ProductRepository(apiClient: apiClient),
        ),
      );
      await tester.pumpAndSettle();

      // Navigate from Dashboard to Manage Products
      await tester.ensureVisible(find.text('Manage Products'));
      await tester.tap(find.text('Manage Products'));
      await tester.pumpAndSettle();

      expect(find.text('My Products'), findsOneWidget);
      expect(find.text('Organic Tomatoes'), findsOneWidget);
      expect(find.text('Sweet Mangoes'), findsOneWidget);

      // Search by name
      await tester.enterText(
        find.widgetWithText(TextField, 'Search products by name...'),
        'Mango',
      );
      await tester.pumpAndSettle();
      expect(find.text('Sweet Mangoes'), findsOneWidget);
      expect(find.text('Organic Tomatoes'), findsNothing);

      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('Organic Tomatoes'), findsOneWidget);

      // Filter by Unavailable
      await tester.tap(find.widgetWithText(ChoiceChip, 'Unavailable'));
      await tester.pumpAndSettle();
      expect(find.text('Sweet Mangoes'), findsOneWidget);
      expect(find.text('Organic Tomatoes'), findsNothing);

      await tester.tap(find.widgetWithText(ChoiceChip, 'All'));
      await tester.pumpAndSettle();

      // Filter by Category
      await tester.tap(find.widgetWithText(ChoiceChip, 'Fruits'));
      await tester.pumpAndSettle();
      expect(find.text('Sweet Mangoes'), findsOneWidget);
      expect(find.text('Organic Tomatoes'), findsNothing);

      await tester.tap(find.widgetWithText(ChoiceChip, 'All Categories'));
      await tester.pumpAndSettle();

      // Add product
      await tester.tap(
        find.widgetWithText(FloatingActionButton, 'Add Product'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Create Product'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter product name'),
        'Fresh Carrots',
      );
      await tester.ensureVisible(find.text('Select category'));
      await tester.tap(find.text('Select category'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vegetables').last);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter price'),
        '50',
      );
      await tester.ensureVisible(find.text('Select unit'));
      await tester.tap(find.text('Select unit'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1 kg').last);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter quantity'),
        '15',
      );
      await tester.ensureVisible(find.text('Create Product'));
      await tester.tap(find.text('Create Product'));
      await tester.pumpAndSettle();

      expect(find.text('Fresh Carrots'), findsOneWidget);
      expect(find.text('Product created successfully'), findsOneWidget);

      // Edit product p1 (scroll past FAB first)
      await tester.drag(find.byType(ListView), const Offset(0, -180));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Edit product').at(1));
      await tester.pumpAndSettle();
      expect(find.text('Edit Product'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter product name'),
        'Cherry Tomatoes',
      );
      await tester.ensureVisible(find.text('Save Changes'));
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      expect(find.text('Cherry Tomatoes'), findsOneWidget);

      // Toggle availability on p1
      await tester.tap(find.byType(Switch).at(1));
      await tester.pumpAndSettle();
      expect(find.text('Out of Stock'), findsWidgets);

      // Delete product p2 (Sweet Mangoes) — scroll to bottom so it clears the FAB and SnackBar
      await tester.drag(find.byType(ListView), const Offset(0, -450));
      await tester.pumpAndSettle(const Duration(seconds: 5));
      await tester.tap(find.byTooltip('Delete product').last);
      await tester.pumpAndSettle();
      expect(find.text('Delete Product'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Sweet Mangoes'), findsNothing);
      expect(find.text('Product deleted successfully'), findsOneWidget);
    },
  );

  testWidgets('Empty product list shows empty state', (
    WidgetTester tester,
  ) async {
    final tokenStorage = await _seedAuthenticatedOwner();

    final mockHttp = MockClient((request) async {
      if (request.url.path == '/api/shops/my-shop') {
        return http.Response(
          jsonEncode({'success': true, 'shop': _shopJson()}),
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
        productRepository: ProductRepository(apiClient: apiClient),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Manage Products'));
    await tester.tap(find.text('Manage Products'));
    await tester.pumpAndSettle();

    expect(find.text('No products in your shop'), findsOneWidget);
    expect(find.text('Add First Product'), findsOneWidget);
  });

  testWidgets('API validation error is shown on Add Product form', (
    WidgetTester tester,
  ) async {
    final tokenStorage = await _seedAuthenticatedOwner();

    final mockHttp = MockClient((request) async {
      if (request.url.path == '/api/shops/my-shop') {
        return http.Response(
          jsonEncode({'success': true, 'shop': _shopJson()}),
          200,
        );
      }
      if (request.url.path == '/api/products/my-products') {
        return http.Response(
          jsonEncode({'success': true, 'count': 0, 'products': []}),
          200,
        );
      }
      if (request.url.path == '/api/products' && request.method == 'POST') {
        return http.Response(
          jsonEncode({
            'success': false,
            'message': 'Offer price must be between zero and selling price',
          }),
          400,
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
        productRepository: ProductRepository(apiClient: apiClient),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Add Product'));
    await tester.tap(find.text('Add Product'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Enter product name'),
      'Apples',
    );
    await tester.ensureVisible(find.text('Select category'));
    await tester.tap(find.text('Select category'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fruits').last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Enter price'),
      '100',
    );
    await tester.ensureVisible(find.text('Select unit'));
    await tester.tap(find.text('Select unit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 kg').last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Enter quantity'),
      '5',
    );

    await tester.ensureVisible(find.text('Create Product'));
    await tester.tap(find.text('Create Product'));
    await tester.pumpAndSettle();

    expect(
      find.text('Offer price must be between zero and selling price'),
      findsOneWidget,
    );
  });

  testWidgets('Inactive shop restricts product management on ProductsScreen', (
    WidgetTester tester,
  ) async {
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
          jsonEncode({
            'success': true,
            'count': 2,
            'products': _initialProductsJson(),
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

    await tester.pumpWidget(
      VeghamOwnerApp(
        tokenStorage: tokenStorage,
        apiClient: apiClient,
        authRepository: AuthRepository(
          apiClient: apiClient,
          tokenStorage: tokenStorage,
        ),
        dashboardRepository: DashboardRepository(apiClient: apiClient),
        productRepository: ProductRepository(apiClient: apiClient),
      ),
    );
    await tester.pumpAndSettle();

    // Manage Products is locked on Dashboard for inactive shop
    expect(find.text('Requires active shop'), findsNWidgets(2));
  });
}
