import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:Maha_chai/models/eCommerce/shop/nearest_shop_model.dart';
import 'package:Maha_chai/services/eCommerce/shop_service/nearest_shop_service.dart';

class NearestShopController extends StateNotifier<NearestShopState> {
  final Ref ref;
  NearestShopController(this.ref) : super(NearestShopState.initial());

  Future<void> checkNearestShop({
    required double latitude,
    required double longitude,
  }) async {
    state = NearestShopState.loading();
    try {
      debugPrint('NearestShopController: Checking shop for lat: $latitude, lng: $longitude');
      
      final response = await ref.read(nearestShopServiceProvider).getNearestShop(
            latitude: latitude,
            longitude: longitude,
          );

      debugPrint('NearestShopController: Response status: ${response.status}');
      debugPrint('NearestShopController: isSuccess: ${response.isSuccess}');
      debugPrint('NearestShopController: has nearestShop: ${response.nearestShop != null}');
      debugPrint('NearestShopController: error message: ${response.message}');

      if (response.isSuccess && response.nearestShop != null) {
        debugPrint('NearestShopController: Shop found! Shop ID: ${response.nearestShop!.shopId}, Distance: ${response.nearestShop!.distanceKm} km');
        state = NearestShopState.success(response.nearestShop!);
      } else {
        final errorMsg = response.message ?? 'No shop found within 5 km';
        debugPrint('NearestShopController: No shop found. Error: $errorMsg');
        state = NearestShopState.error(errorMsg);
      }
    } catch (e, stackTrace) {
      debugPrint('NearestShopController: Exception caught: $e');
      debugPrint('NearestShopController: Stack trace: $stackTrace');
      state = NearestShopState.error('Failed to check nearest shop: $e');
    }
  }

  void reset() {
    state = NearestShopState.initial();
  }
}

final nearestShopControllerProvider =
    StateNotifierProvider<NearestShopController, NearestShopState>(
        (ref) => NearestShopController(ref));

class NearestShopState {
  final bool isLoading;
  final NearestShopModel? nearestShop;
  final String? errorMessage;
  final bool hasChecked;

  NearestShopState({
    required this.isLoading,
    this.nearestShop,
    this.errorMessage,
    required this.hasChecked,
  });

  factory NearestShopState.initial() {
    return NearestShopState(
      isLoading: false,
      hasChecked: false,
    );
  }

  factory NearestShopState.loading() {
    return NearestShopState(
      isLoading: true,
      hasChecked: false,
    );
  }

  factory NearestShopState.success(NearestShopModel shop) {
    return NearestShopState(
      isLoading: false,
      nearestShop: shop,
      hasChecked: true,
    );
  }

  factory NearestShopState.error(String message) {
    return NearestShopState(
      isLoading: false,
      errorMessage: message,
      hasChecked: true,
    );
  }

  bool get canPlaceOrder => nearestShop != null && errorMessage == null;
}

