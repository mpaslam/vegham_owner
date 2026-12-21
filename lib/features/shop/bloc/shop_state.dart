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

/// Failure state when loading or registering a shop fails.
final class ShopFailure extends ShopState {
  const ShopFailure({required this.message, this.isUnauthorized = false});

  final String message;
  final bool isUnauthorized;

  @override
  List<Object?> get props => [message, isUnauthorized];
}
