import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_exception.dart';
import '../models/shop_model.dart';
import '../repository/shop_repository.dart';

part 'shop_event.dart';
part 'shop_state.dart';

/// Manages shop registration and status state using flutter_bloc.
class ShopBloc extends Bloc<ShopEvent, ShopState> {
  ShopBloc({required this._shopRepository}) : super(const ShopInitial()) {
    on<ShopLoadRequested>((event, emit) async {
      if (state is ShopLoading) {
        return;
      }
      if (!event.forceRefresh &&
          (state is ShopLoaded || state is ShopRegistrationSuccess)) {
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

    on<ShopResetRequested>((event, emit) {
      emit(const ShopInitial());
    });
  }

  final ShopRepository _shopRepository;
}
