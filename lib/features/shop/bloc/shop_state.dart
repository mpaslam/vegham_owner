part of 'shop_bloc.dart';

/// Base class for shop feature states.
sealed class ShopState extends Equatable {
  const ShopState();

  @override
  List<Object?> get props => [];
}

/// Initial state before shop status is loaded.
final class ShopInitial extends ShopState {
  const ShopInitial();
}

/// Loading state while fetching the owner's shop.
final class ShopLoading extends ShopState {
  const ShopLoading();
}

/// Loaded state holding the owner's [shop] (or `null` when none exists).
final class ShopLoaded extends ShopState {
  const ShopLoaded({required this.shop});

  final ShopModel? shop;

  @override
  List<Object?> get props => [shop];
}

/// Loading state while uploading a shop image to GridFS.
final class ShopImageUploading extends ShopState {
  const ShopImageUploading({this.shop, this.localFilePath});

  final ShopModel? shop;
  final String? localFilePath;

  @override
  List<Object?> get props => [shop, localFilePath];
}

/// State emitted when a shop image has been uploaded successfully.
final class ShopImageUploaded extends ShopState {
  const ShopImageUploaded({
    required this.imageUrl,
    this.shop,
    this.localFilePath,
  });

  final String imageUrl;
  final ShopModel? shop;
  final String? localFilePath;

  @override
  List<Object?> get props => [imageUrl, shop, localFilePath];
}

/// Loading state while submitting shop registration.
final class ShopRegistrationLoading extends ShopState {
  const ShopRegistrationLoading();
}

/// State emitted when shop registration succeeds.
final class ShopRegistrationSuccess extends ShopState {
  const ShopRegistrationSuccess({required this.shop, required this.message});

  final ShopModel shop;
  final String message;

  @override
  List<Object?> get props => [shop, message];
}

/// Loading state while updating existing shop details & business hours.
final class ShopUpdating extends ShopState {
  const ShopUpdating({this.shop});

  final ShopModel? shop;

  @override
  List<Object?> get props => [shop];
}

/// State emitted when shop details & business hours are updated successfully.
final class ShopUpdated extends ShopState {
  const ShopUpdated({required this.shop, required this.message});

  final ShopModel shop;
  final String message;

  @override
  List<Object?> get props => [shop, message];
}

/// Failure state when loading, uploading, registering, or updating a shop fails.
final class ShopFailure extends ShopState {
  const ShopFailure({
    required this.message,
    this.isUnauthorized = false,
    this.shop,
  });

  final String message;
  final bool isUnauthorized;
  final ShopModel? shop;

  @override
  List<Object?> get props => [message, isUnauthorized, shop];
}
