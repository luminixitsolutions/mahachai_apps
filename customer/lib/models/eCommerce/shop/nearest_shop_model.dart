class NearestShopModel {
  final int shopId;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final double distanceKm;
  final double deliveryCharge;
  final double minOrderAmount;
  final String openingTime;
  final String closingTime;
  final String estimatedDeliveryTime;

  NearestShopModel({
    required this.shopId,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.distanceKm,
    required this.deliveryCharge,
    required this.minOrderAmount,
    required this.openingTime,
    required this.closingTime,
    required this.estimatedDeliveryTime,
  });

  factory NearestShopModel.fromJson(Map<String, dynamic> json) {
    return NearestShopModel(
      shopId: json['shop_id'] as int,
      name: json['name'] as String,
      address: json['address'] as String,
      latitude: _toDouble(json['latitude']),
      longitude: _toDouble(json['longitude']),
      distanceKm: _toDouble(json['distance_km']),
      deliveryCharge: _toDouble(json['delivery_charge']),
      minOrderAmount: _toDouble(json['min_order_amount']),
      openingTime: json['opening_time'] as String,
      closingTime: json['closing_time'] as String,
      estimatedDeliveryTime: json['estimated_delivery_time'] as String,
    );
  }

  static double _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    if (value is String) {
      return double.tryParse(value) ?? 0.0;
    }
    return 0.0;
  }
}

class NearestShopResponse {
  final String status;
  final NearestShopModel? nearestShop;
  final String? message;

  NearestShopResponse({
    required this.status,
    this.nearestShop,
    this.message,
  });

  factory NearestShopResponse.fromJson(Map<String, dynamic> json) {
    try {
      final status = json['status'] as String? ?? 'error';
      NearestShopModel? shop;
      
      if (json['nearest_shop'] != null) {
        try {
          shop = NearestShopModel.fromJson(
            json['nearest_shop'] as Map<String, dynamic>,
          );
        } catch (e) {
          // If parsing shop fails, continue without shop
        }
      }
      
      return NearestShopResponse(
        status: status,
        nearestShop: shop,
        message: json['message'] as String?,
      );
    } catch (e) {
      return NearestShopResponse(
        status: 'error',
        message: 'Failed to parse response',
      );
    }
  }

  bool get isSuccess => status == 'success' && nearestShop != null;
  bool get isError => status == 'error';
}

