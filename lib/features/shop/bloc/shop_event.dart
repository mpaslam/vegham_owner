part of 'shop_bloc.dart';

/// Base class for shop feature events.
sealed class ShopEvent extends Equatable {
  const ShopEvent();

  @override
  List<Object?> get props => [];
}

/// Dispatched to load the authenticated owner's shop via `GET /api/shops/my-shop`.
final class ShopLoadRequested extends ShopEvent {
  const ShopLoadRequested({this.forceRefresh = false});

  final bool forceRefresh;

  @override
  List<Object?> get props => [forceRefresh];
}

/// Dispatched when the owner submits the shop registration form.
final class ShopRegistrationRequested extends ShopEvent {
  const ShopRegistrationRequested({
    required this.shopName,
    required this.ownerName,
    required this.phone,
    required this.category,
    required this.address,
    required this.deliveryZone,
    this.email,
  });

  final String shopName;
  final String ownerName;
  final String phone;
  final String category;
  final String address;
  final String deliveryZone;
  final String? email;

  @override
  List<Object?> get props => [
    shopName,
    ownerName,
    phone,
    category,
    address,
    deliveryZone,
    email,
  ];
}

/// Dispatched on logout to clear cached shop state.
final class ShopResetRequested extends ShopEvent {
  const ShopResetRequested();
}
