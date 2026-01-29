class DriverLocationPoint {
  DriverLocationPoint({
    required this.latitude,
    required this.longitude,
    this.updatedAt,
  });

  final double? latitude;
  final double? longitude;
  final DateTime? updatedAt;

  factory DriverLocationPoint.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return DriverLocationPoint(latitude: null, longitude: null);
    }

    return DriverLocationPoint(
      latitude: _toDouble(json['latitude']),
      longitude: _toDouble(json['longitude']),
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'])
          : null,
    );
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }
}

class DriverSummary {
  DriverSummary({
    required this.id,
    this.name,
    this.phone,
    this.photo,
    required this.isOnline,
    required this.isAvailable,
    required this.currentLocation,
  });

  final int? id;
  final String? name;
  final String? phone;
  final String? photo;
  final bool isOnline;
  final bool isAvailable;
  final DriverLocationPoint currentLocation;

  factory DriverSummary.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return DriverSummary(
        id: null,
        name: null,
        phone: null,
        photo: null,
        isOnline: false,
        isAvailable: false,
        currentLocation: DriverLocationPoint.fromJson(null),
      );
    }

    return DriverSummary(
      id: json['id'] as int?,
      name: json['name'] as String?,
      phone: json['phone'] as String?,
      photo: json['photo'] as String?,
      isOnline: json['is_online'] == true,
      isAvailable: json['is_available'] == true,
      currentLocation: DriverLocationPoint.fromJson(
          json['current_location'] as Map<String, dynamic>?),
    );
  }
}

class LatLngPoint {
  LatLngPoint({
    required this.latitude,
    required this.longitude,
  });

  final double? latitude;
  final double? longitude;

  factory LatLngPoint.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return LatLngPoint(latitude: null, longitude: null);
    }

    return LatLngPoint(
      latitude: DriverLocationPoint._toDouble(json['latitude']),
      longitude: DriverLocationPoint._toDouble(json['longitude']),
    );
  }
}

class OrderTracking {
  OrderTracking({
    required this.orderId,
    required this.orderCode,
    required this.status,
    required this.driverAssigned,
    required this.isTrackingActive,
    required this.distanceKm,
    required this.etaMinutes,
    required this.estimatedArrivalAt,
    required this.customerLocation,
    required this.shopLocation,
    required this.delivered,
    required this.driver,
  });

  final int orderId;
  final String orderCode;
  final String status;
  final bool driverAssigned;
  final bool isTrackingActive;
  final double? distanceKm;
  final int? etaMinutes;
  final DateTime? estimatedArrivalAt;
  final LatLngPoint customerLocation;
  final LatLngPoint shopLocation;
  final bool delivered;
  final DriverSummary driver;

  factory OrderTracking.fromJson(Map<String, dynamic> json) {
    return OrderTracking(
      orderId: json['order_id'] as int,
      orderCode: json['order_code'] ?? '',
      status: json['status'] ?? '',
      driverAssigned: json['driver_assigned'] == true,
      isTrackingActive: json['is_tracking_active'] == true,
      distanceKm: DriverLocationPoint._toDouble(json['distance_km']),
      etaMinutes: json['eta_minutes'] == null
          ? null
          : int.tryParse(json['eta_minutes'].toString()),
      estimatedArrivalAt: json['estimated_arrival_at'] != null
          ? DateTime.tryParse(json['estimated_arrival_at'])
          : null,
      customerLocation: LatLngPoint.fromJson(
          json['customer_location'] as Map<String, dynamic>?),
      shopLocation:
          LatLngPoint.fromJson(json['shop_location'] as Map<String, dynamic>?),
      delivered: json['delivered'] == true,
      driver: DriverSummary.fromJson(json['driver'] as Map<String, dynamic>?),
    );
  }
}

class OrderTrackingResponse {
  OrderTrackingResponse({required this.message, required this.tracking});

  final String message;
  final OrderTracking tracking;

  factory OrderTrackingResponse.fromJson(Map<String, dynamic> json) {
    return OrderTrackingResponse(
      message: json['message'] ?? '',
      tracking: OrderTracking.fromJson(
        json['data']?['tracking'] as Map<String, dynamic>,
      ),
    );
  }
}




