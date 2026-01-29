import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:Maha_chai/config/app_constants.dart';
import 'package:Maha_chai/models/eCommerce/shop/nearest_shop_model.dart';
import 'package:Maha_chai/utils/api_client.dart';

class NearestShopService {
  final Ref ref;
  NearestShopService(this.ref);

  Future<NearestShopResponse> getNearestShop({
    required double latitude,
    required double longitude,
  }) async {
    try {
      debugPrint('Checking nearest shop for lat: $latitude, lng: $longitude');
      final url = '${AppConstants.getNearestShop}?latitude=$latitude&longitude=$longitude';
      debugPrint('API URL: $url');
      
      final response = await ref.read(apiClientProvider).get(
        AppConstants.getNearestShop,
        query: {
          'latitude': latitude.toString(),
          'longitude': longitude.toString(),
        },
      );

      debugPrint('API Response Status: ${response.statusCode}');
      debugPrint('API Response Data: ${response.data}');

      if (response.statusCode == 200) {
        // Handle both Map and dynamic response
        Map<String, dynamic> responseData;
        if (response.data is Map) {
          responseData = response.data as Map<String, dynamic>;
        } else if (response.data is String) {
          // If response is a string, try to parse it
          debugPrint('Response is string, attempting to parse...');
          return NearestShopResponse(
            status: 'error',
            message: 'Invalid response format',
          );
        } else {
          responseData = response.data as Map<String, dynamic>;
        }

        final nearestShopResponse = NearestShopResponse.fromJson(responseData);
        debugPrint('Parsed Response - Status: ${nearestShopResponse.status}');
        debugPrint('Has Shop: ${nearestShopResponse.nearestShop != null}');
        
        return nearestShopResponse;
      } else {
        debugPrint('API returned non-200 status: ${response.statusCode}');
        return NearestShopResponse(
          status: 'error',
          message: 'Failed to fetch nearest shop',
        );
      }
    } catch (e, stackTrace) {
      debugPrint('Error in getNearestShop: $e');
      debugPrint('Stack trace: $stackTrace');
      return NearestShopResponse(
        status: 'error',
        message: 'No shop found within 5 km',
      );
    }
  }
}

final nearestShopServiceProvider = Provider((ref) => NearestShopService(ref));

