import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vegham_owner/core/network/api_client.dart';
import 'package:vegham_owner/core/storage/token_storage.dart';
import 'package:vegham_owner/features/auth/models/auth_user.dart';
import 'package:vegham_owner/features/auth/repository/auth_repository.dart';
import 'package:vegham_owner/features/dashboard/repository/dashboard_repository.dart';
import 'package:vegham_owner/features/profile/repository/profile_repository.dart';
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
        name: 'Amina',
        email: 'amina@vegham.com',
        role: 'owner',
      ).toJson(),
    ),
  });
  return TokenStorage();
}

void main() {
  testWidgets(
    'ProfileScreen displays account & shop info, navigates to ShopDetailsScreen, and logs out',
    (WidgetTester tester) async {
      final tokenStorage = await _seedAuthenticatedOwner();

      final mockHttp = MockClient((request) async {
        if (request.url.path == '/api/shops/my-shop') {
          return http.Response(
            jsonEncode({
              'success': true,
              'shop': {
                '_id': 'shop-1',
                'shopName': 'Green Valley Mart',
                'ownerName': 'Amina',
                'phone': '9876543210',
                'email': 'mart@vegham.com',
                'category': 'Vegetables & Fruits',
                'address': '12 Market Road, Kochi',
                'deliveryZone': 'Kochi Central',
                'shopImage': '',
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
      final shopRepo = ShopRepository(apiClient: apiClient);

      await tester.pumpWidget(
        VeghamOwnerApp(
          tokenStorage: tokenStorage,
          apiClient: apiClient,
          authRepository: AuthRepository(
            apiClient: apiClient,
            tokenStorage: tokenStorage,
          ),
          dashboardRepository: DashboardRepository(apiClient: apiClient),
          shopRepository: shopRepo,
          profileRepository: ProfileRepository(
            tokenStorage: tokenStorage,
            shopRepository: shopRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Navigate to Profile via AppBar icon
      await tester.tap(find.byTooltip('Profile').first);
      await tester.pumpAndSettle();

      expect(find.text('Owner Profile'), findsOneWidget);
      expect(find.text('Account Information'), findsOneWidget);
      expect(find.text('Shop Information'), findsOneWidget);
      expect(find.text('Amina'), findsWidgets);
      expect(find.text('amina@vegham.com'), findsWidgets);
      expect(find.text('9876543210'), findsOneWidget);
      expect(find.text('Green Valley Mart'), findsOneWidget);
      expect(find.text('Approved'), findsOneWidget);

      // Navigate to Shop Details from Profile
      await tester.ensureVisible(find.text('View Shop Details'));
      await tester.tap(find.text('View Shop Details'));
      await tester.pumpAndSettle();

      expect(find.text('Shop Details'), findsOneWidget);
      expect(find.text('12 Market Road, Kochi'), findsOneWidget);
      expect(find.text('Kochi Central'), findsOneWidget);
      expect(
        find.text(
          'Shop details are currently read-only. Contact the VEGHAM DELIVERY administrator if your store details need updates.',
        ),
        findsOneWidget,
      );

      // Back to Profile and Logout
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Logout'));
      await tester.tap(find.text('Logout'));
      await tester.pumpAndSettle();

      expect(find.text('Welcome back, Partner'), findsOneWidget);
      expect(await tokenStorage.getToken(), isNull);
    },
  );
}
