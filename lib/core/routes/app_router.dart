import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../core/storage/token_storage.dart';
import '../../features/auth/bloc/auth_bloc.dart';
import '../../features/auth/ui/login_screen.dart';
import '../../features/auth/ui/register_screen.dart';
import '../../features/dashboard/ui/dashboard_screen.dart';
import '../../features/onboarding/ui/onboarding_screen.dart';
import '../../features/products/bloc/products_bloc.dart';
import '../../features/products/models/product.dart';
import '../../features/products/ui/add_product_screen.dart';
import '../../features/products/ui/products_screen.dart';
import '../../features/profile/ui/profile_screen.dart';
import '../../features/shop/models/shop_model.dart';
import '../../features/shop/ui/edit_shop_screen.dart';
import '../../features/shop/ui/shop_details_screen.dart';
import '../../features/shop/ui/shop_registration_screen.dart';
import '../../features/shop/ui/shop_status_screen.dart';

class AppRoutes {
  AppRoutes._();

  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String dashboard = '/dashboard';
  static const String shopRegistration = '/shop-registration';
  static const String shopStatus = '/shop-status';
  static const String shopDetails = '/shop-details';
  static const String editShop = '/shop-edit';
  static const String products = '/products';
  static const String addProduct = '/products/add';
  static String editProduct(String id) => '/products/edit/$id';
  static const String profile = '/profile';
}

/// Bridges a [Stream] (such as [AuthBloc.stream]) to GoRouter's [Listenable].
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.asBroadcastStream().listen((_) {
      notifyListeners();
    });
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

/// Application router configuration using GoRouter.
class AppRouter {
  AppRouter._();

  static GoRouter createRouter(
    AuthBloc authBloc, {
    TokenStorage? tokenStorage,
  }) {
    final storage = tokenStorage ?? TokenStorage();

    return GoRouter(
      initialLocation: AppRoutes.onboarding,
      refreshListenable: GoRouterRefreshStream(authBloc.stream),
      redirect: (context, routerState) async {
        final authState = authBloc.state;
        final location = routerState.matchedLocation;
        final isAuthRoute =
            location == AppRoutes.login ||
            location == AppRoutes.register ||
            location == AppRoutes.onboarding;

        if (authState is AuthAuthenticated) {
          if (isAuthRoute) {
            return AppRoutes.dashboard;
          }
          return null;
        }

        if (location == AppRoutes.onboarding) {
          final onboardingSeen = await storage.isOnboardingSeen();
          return onboardingSeen ? AppRoutes.login : null;
        }

        if (!isAuthRoute) {
          return AppRoutes.login;
        }

        return null;
      },
      routes: [
        GoRoute(
          path: AppRoutes.onboarding,
          name: 'onboarding',
          builder: (context, state) => const OnboardingScreen(),
        ),
        GoRoute(
          path: AppRoutes.login,
          name: 'login',
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: AppRoutes.register,
          name: 'register',
          builder: (context, state) => const RegisterScreen(),
        ),
        GoRoute(
          path: AppRoutes.dashboard,
          name: 'dashboard',
          builder: (context, state) => const DashboardScreen(),
        ),
        GoRoute(
          path: AppRoutes.shopRegistration,
          name: 'shopRegistration',
          builder: (context, state) => const ShopRegistrationScreen(),
        ),
        GoRoute(
          path: AppRoutes.shopStatus,
          name: 'shopStatus',
          builder: (context, state) => const ShopStatusScreen(),
        ),
        GoRoute(
          path: AppRoutes.shopDetails,
          name: 'shopDetails',
          builder: (context, state) => const ShopDetailsScreen(),
        ),
        GoRoute(
          path: AppRoutes.editShop,
          name: 'editShop',
          builder: (context, state) => EditShopScreen(
            shop: state.extra is ShopModel ? state.extra as ShopModel : null,
          ),
        ),
        GoRoute(
          path: AppRoutes.products,
          name: 'products',
          builder: (context, state) => const ProductsScreen(),
        ),
        GoRoute(
          path: AppRoutes.addProduct,
          name: 'addProduct',
          builder: (context, state) => AddProductScreen(
            product: state.extra is Product ? state.extra as Product : null,
          ),
        ),
        GoRoute(
          path: '/products/edit/:id',
          name: 'editProduct',
          builder: (context, state) {
            Product? product = state.extra is Product
                ? state.extra as Product
                : null;
            if (product == null) {
              final id = state.pathParameters['id'];
              final productsState = context.read<ProductsBloc>().state;
              final list = switch (productsState) {
                ProductsLoaded(:final products) => products,
                ProductsActionSuccess(:final products) => products,
                ProductsFailure(:final products) => products,
                _ => null,
              };
              if (id != null && list != null) {
                for (final item in list) {
                  if (item.id == id) {
                    product = item;
                    break;
                  }
                }
              }
            }
            return AddProductScreen(product: product);
          },
        ),
        GoRoute(
          path: AppRoutes.profile,
          name: 'profile',
          builder: (context, state) => const ProfileScreen(),
        ),
      ],
    );
  }
}
