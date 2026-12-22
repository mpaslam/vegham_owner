import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_exception.dart';
import '../models/business_hours_model.dart';
import '../models/shop_model.dart';
import '../repository/shop_repository.dart';

part 'shop_event.dart';
part 'shop_state.dart';

/// Manages shop registration, image upload, details fetching, and updates using flutter_bloc.
class ShopBloc extends Bloc<ShopEvent, ShopState> {
  ShopBloc({required this._shopRepository}) : super(const ShopInitial()) {
    on<ShopLoadRequested>((event, emit) async {
      if (state is ShopLoading) {
        return;
      }
      if (!event.forceRefresh &&
          (state is ShopLoaded ||
              state is ShopRegistrationSuccess ||
              state is ShopUpdated)) {
        return;
      }

      emit(const ShopLoading());
      try {
        final shop = await _shopRepository.getMyShop();
        emit(ShopLoaded(shop: shop));
      } on ApiException catch (e) {
        emit(ShopFailure(message: e.message, isUnauthorized: e.isUnauthorized));
      } catch (_) {
        emit(
          const ShopFailure(
            message: 'Unable to load shop details. Please try again.',
          ),
        );
      }
    });

    on<ShopDetailsRefreshRequested>((event, emit) async {
      final currentShop = _currentShopFromState(state);
      try {
        final shop = await _shopRepository.getMyShop();
        emit(ShopLoaded(shop: shop));
      } on ApiException catch (e) {
        emit(
          ShopFailure(
            message: e.message,
            isUnauthorized: e.isUnauthorized,
            shop: currentShop,
          ),
        );
      } catch (_) {
        emit(
          ShopFailure(
            message: 'Unable to refresh shop details. Please try again.',
            shop: currentShop,
          ),
        );
      }
    });

    on<ShopImageSelected>(_onImageUpload);
    on<ShopImageUploadRequested>(_onImageUpload);

    on<ShopImageCleared>((event, emit) {
      final currentShop = _currentShopFromState(state);
      if (currentShop != null) {
        emit(ShopLoaded(shop: currentShop));
      } else {
        emit(const ShopInitial());
      }
    });

    on<ShopRegistrationRequested>((event, emit) async {
      if (state is ShopRegistrationLoading) {
        return;
      }

      emit(const ShopRegistrationLoading());
      try {
        final result = await _shopRepository.registerShop(
          shopName: event.shopName,
          ownerName: event.ownerName,
          phone: event.phone,
          category: event.category,
          address: event.address,
          deliveryZone: event.deliveryZone,
          email: event.email,
          shopImage: event.shopImage,
          businessHours: event.businessHours,
        );
        emit(
          ShopRegistrationSuccess(shop: result.shop, message: result.message),
        );
      } on ApiException catch (e) {
        emit(ShopFailure(message: e.message, isUnauthorized: e.isUnauthorized));
      } catch (_) {
        emit(
          const ShopFailure(
            message: 'Unable to register shop. Please try again.',
          ),
        );
      }
    });

    on<ShopDetailsUpdateRequested>((event, emit) async {
      if (state is ShopUpdating) {
        return;
      }

      final currentShop = _currentShopFromState(state);
      emit(ShopUpdating(shop: currentShop));
      try {
        final result = await _shopRepository.updateMyShop(
          shopName: event.shopName,
          ownerName: event.ownerName,
          phone: event.phone,
          category: event.category,
          address: event.address,
          deliveryZone: event.deliveryZone,
          email: event.email,
          shopImage: event.shopImage,
          businessHours: event.businessHours,
        );
        emit(ShopUpdated(shop: result.shop, message: result.message));
      } on ApiException catch (e) {
        emit(
          ShopFailure(
            message: e.message,
            isUnauthorized: e.isUnauthorized,
            shop: currentShop,
          ),
        );
      } catch (_) {
        emit(
          ShopFailure(
            message: 'Unable to update shop details. Please try again.',
            shop: currentShop,
          ),
        );
      }
    });

    on<ShopResetRequested>((event, emit) {
      emit(const ShopInitial());
    });
  }

  final ShopRepository _shopRepository;

  Future<void> _onImageUpload(ShopEvent event, Emitter<ShopState> emit) async {
    final filePath = switch (event) {
      ShopImageSelected(:final filePath) => filePath,
      ShopImageUploadRequested(:final filePath) => filePath,
      _ => '',
    };
    if (filePath.isEmpty) return;

    final currentShop = _currentShopFromState(state);
    emit(ShopImageUploading(shop: currentShop, localFilePath: filePath));
    try {
      final imageUrl = await _shopRepository.uploadShopImage(filePath);
      emit(
        ShopImageUploaded(
          imageUrl: imageUrl,
          shop: currentShop,
          localFilePath: filePath,
        ),
      );
    } on ApiException catch (e) {
      emit(
        ShopFailure(
          message: e.message,
          isUnauthorized: e.isUnauthorized,
          shop: currentShop,
        ),
      );
    } catch (_) {
      emit(
        ShopFailure(
          message: 'Unable to upload shop image. Please try again.',
          shop: currentShop,
        ),
      );
    }
  }

  ShopModel? _currentShopFromState(ShopState s) {
    return switch (s) {
      ShopLoaded(:final shop) => shop,
      ShopImageUploading(:final shop) => shop,
      ShopImageUploaded(:final shop) => shop,
      ShopRegistrationSuccess(:final shop) => shop,
      ShopUpdating(:final shop) => shop,
      ShopUpdated(:final shop) => shop,
      ShopFailure(:final shop) => shop,
      _ => null,
    };
  }
}
