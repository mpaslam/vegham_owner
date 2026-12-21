import 'package:equatable/equatable.dart';

import 'dashboard_product.dart';
import 'owner_shop.dart';

/// Aggregated shop and product data for the Owner Dashboard.
class DashboardData extends Equatable {
  const DashboardData({
    required this.shop,
    required this.products,
    this.productsError,
  });

  final OwnerShop? shop;
  final List<DashboardProduct> products;
  final String? productsError;

  int get totalProducts => products.length;

  int get availableProducts => products.where((p) => p.isAvailable).length;

  int get unavailableProducts => products.where((p) => !p.isAvailable).length;

  List<DashboardProduct> get recentProducts => products.take(5).toList();

  @override
  List<Object?> get props => [shop, products, productsError];
}
