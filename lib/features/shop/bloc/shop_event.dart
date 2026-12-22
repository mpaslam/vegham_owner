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

/// Dispatched to force-refresh the owner's shop details.
final class ShopDetailsRefreshRequested extends ShopEvent {
  const ShopDetailsRefreshRequested();
}

/// Dispatched when the owner selects a shop image from the gallery.
final class ShopImageSelected extends ShopEvent {
  const ShopImageSelected({required this.filePath});

  final String filePath;

  @override
  List<Object?> get props => [filePath];
}

/// Dispatched to upload a selected shop image to GridFS via `POST /api/shops/upload-image`.
final class ShopImageUploadRequested extends ShopEvent {
  const ShopImageUploadRequested({required this.filePath});

  final String filePath;

  @override
  List<Object?> get props => [filePath];
}

/// Dispatched when the owner clears a selected/uploaded shop image.
final class ShopImageCleared extends ShopEvent {
  const ShopImageCleared();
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
    this.shopImage,
    this.businessHours,
  });

  final String shopName;
  final String ownerName;
  final String phone;
  final String category;
  final String address;
  final String deliveryZone;
  final String? email;
  final String? shopImage;
  final BusinessHoursModel? businessHours;

  @override
  List<Object?> get props => [
    shopName,
    ownerName,
    phone,
    category,
    address,
    deliveryZone,
    email,
    shopImage,
    businessHours,
  ];
}

/// Dispatched when the owner saves updated shop details & business hours via `PATCH /api/shops/my-shop`.
final class ShopDetailsUpdateRequested extends ShopEvent {
  const ShopDetailsUpdateRequested({
    required this.shopName,
    required this.ownerName,
    required this.phone,
    required this.category,
    required this.address,
    required this.deliveryZone,
    this.email,
    this.shopImage,
    required this.businessHours,
  });

  final String shopName;
  final String ownerName;
  final String phone;
  final String category;
  final String address;
  final String deliveryZone;
  final String? email;
  final String? shopImage;
  final BusinessHoursModel businessHours;

  @override
  List<Object?> get props => [
    shopName,
    ownerName,
    phone,
    category,
    address,
    deliveryZone,
    email,
    shopImage,
    businessHours,
  ];
}

/// Dispatched on logout to clear cached shop state.
final class ShopResetRequested extends ShopEvent {
  const ShopResetRequested();
}
