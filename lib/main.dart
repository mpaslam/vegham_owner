import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'core/constants/app_constants.dart';
import 'core/network/api_client.dart';
import 'core/routes/app_router.dart';
import 'core/storage/token_storage.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/bloc/auth_bloc.dart';
import 'features/auth/repository/auth_repository.dart';
import 'features/dashboard/bloc/dashboard_bloc.dart';
import 'features/dashboard/repository/dashboard_repository.dart';
import 'features/products/bloc/products_bloc.dart';
import 'features/products/repository/product_repository.dart';
import 'features/profile/bloc/profile_bloc.dart';
import 'features/profile/repository/profile_repository.dart';
import 'features/shop/bloc/shop_bloc.dart';
import 'features/shop/repository/shop_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final tokenStorage = TokenStorage();
  final apiClient = ApiClient(tokenStorage: tokenStorage);
  final authRepository = AuthRepository(
    apiClient: apiClient,
    tokenStorage: tokenStorage,
  );
  final dashboardRepository = DashboardRepository(apiClient: apiClient);
  final productRepository = ProductRepository(apiClient: apiClient);
  final shopRepository = ShopRepository(apiClient: apiClient);
  final profileRepository = ProfileRepository(
    tokenStorage: tokenStorage,
    shopRepository: shopRepository,
  );

  runApp(
    VeghamOwnerApp(
      tokenStorage: tokenStorage,
      apiClient: apiClient,
      authRepository: authRepository,
      dashboardRepository: dashboardRepository,
      productRepository: productRepository,
      shopRepository: shopRepository,
      profileRepository: profileRepository,
    ),
  );
}

class VeghamOwnerApp extends StatefulWidget {
  const VeghamOwnerApp({
    super.key,
    required this.tokenStorage,
    required this.apiClient,
    required this.authRepository,
    this.dashboardRepository,
    this.productRepository,
    this.shopRepository,
    this.profileRepository,
  });

  final TokenStorage tokenStorage;
  final ApiClient apiClient;
  final AuthRepository authRepository;
  final DashboardRepository? dashboardRepository;
  final ProductRepository? productRepository;
  final ShopRepository? shopRepository;
  final ProfileRepository? profileRepository;

  @override
  State<VeghamOwnerApp> createState() => _VeghamOwnerAppState();
}

class _VeghamOwnerAppState extends State<VeghamOwnerApp> {
  late final AuthBloc _authBloc;
  late final DashboardBloc _dashboardBloc;
  late final ProductsBloc _productsBloc;
  late final ShopBloc _shopBloc;
  late final ProfileBloc _profileBloc;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _authBloc = AuthBloc(authRepository: widget.authRepository)
      ..add(const AuthSessionCheckRequested());
    _dashboardBloc = DashboardBloc(
      dashboardRepository:
          widget.dashboardRepository ??
          DashboardRepository(apiClient: widget.apiClient),
    );
    _productsBloc = ProductsBloc(
      productRepository:
          widget.productRepository ??
          ProductRepository(apiClient: widget.apiClient),
    );
    final shopRepo =
        widget.shopRepository ?? ShopRepository(apiClient: widget.apiClient);
    _shopBloc = ShopBloc(shopRepository: shopRepo);
    _profileBloc = ProfileBloc(
      profileRepository:
          widget.profileRepository ??
          ProfileRepository(
            tokenStorage: widget.tokenStorage,
            shopRepository: shopRepo,
          ),
    );
    _router = AppRouter.createRouter(
      _authBloc,
      tokenStorage: widget.tokenStorage,
    );
  }

  @override
  void dispose() {
    _router.dispose();
    _profileBloc.close();
    _shopBloc.close();
    _dashboardBloc.close();
    _productsBloc.close();
    _authBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final productRepository =
        widget.productRepository ??
        ProductRepository(apiClient: widget.apiClient);
    final shopRepository =
        widget.shopRepository ?? ShopRepository(apiClient: widget.apiClient);
    final profileRepository =
        widget.profileRepository ??
        ProfileRepository(
          tokenStorage: widget.tokenStorage,
          shopRepository: shopRepository,
        );

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<TokenStorage>.value(value: widget.tokenStorage),
        RepositoryProvider<ApiClient>.value(value: widget.apiClient),
        RepositoryProvider<AuthRepository>.value(value: widget.authRepository),
        RepositoryProvider<DashboardRepository>.value(
          value:
              widget.dashboardRepository ??
              DashboardRepository(apiClient: widget.apiClient),
        ),
        RepositoryProvider<ProductRepository>.value(value: productRepository),
        RepositoryProvider<ShopRepository>.value(value: shopRepository),
        RepositoryProvider<ProfileRepository>.value(value: profileRepository),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: _authBloc),
          BlocProvider<DashboardBloc>.value(value: _dashboardBloc),
          BlocProvider<ProductsBloc>.value(value: _productsBloc),
          BlocProvider<ShopBloc>.value(value: _shopBloc),
          BlocProvider<ProfileBloc>.value(value: _profileBloc),
        ],
        child: BlocListener<AuthBloc, AuthState>(
          listener: (context, state) {
            if (state is AuthUnauthenticated) {
              _dashboardBloc.add(const DashboardResetRequested());
              _shopBloc.add(const ShopResetRequested());
              _profileBloc.add(const ProfileResetRequested());
            }
          },
          child: MaterialApp.router(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            routerConfig: _router,
          ),
        ),
      ),
    );
  }
}
