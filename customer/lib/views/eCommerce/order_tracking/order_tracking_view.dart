import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';
import 'package:Maha_chai/controllers/eCommerce/order/order_controller.dart';
import 'package:Maha_chai/models/eCommerce/order/order_tracking_model.dart';
import 'package:Maha_chai/config/app_constants.dart';

class OrderTrackingView extends ConsumerStatefulWidget {
  const OrderTrackingView({super.key, required this.orderId});

  final int orderId;

  @override
  ConsumerState<OrderTrackingView> createState() => _OrderTrackingViewState();
}

class _OrderTrackingViewState extends ConsumerState<OrderTrackingView> {
  GoogleMapController? _mapController;
  Set<Marker> _markers = <Marker>{};
  Set<Polyline> _polylines = <Polyline>{};
  LatLng? _driverLatLng;
  LatLng? _customerLatLng;
  LatLng? _shopLatLng;
  OrderTracking? _latestTracking;
  late final ProviderSubscription<AsyncValue<OrderTracking>> _trackingSub;
  bool _followDriver = true;
  BitmapDescriptor? _driverIcon;
  BitmapDescriptor? _shopIcon;
  bool _loadingDriverIcon = false;
  bool _loadingShopIcon = false;
  Polyline? _routePolyline;
  LatLng? _lastRouteDriver;
  LatLng? _lastRouteCustomer;
  LatLng? _lastRouteShop;
  double? _routeDistanceKm;
  double? _fallbackDistanceKm;
  bool _isFetchingRoute = false;
  double? _driverHeading;
  final Dio _directionsDio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );

  @override
  void initState() {
    super.initState();
    _trackingSub = ref.listenManual<AsyncValue<OrderTracking>>(
      orderTrackingControllerProvider(widget.orderId),
      (previous, next) => next.whenData(_updateMap),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadDriverIcon();
    _loadShopIcon();
  }

  @override
  void dispose() {
    _mapController?.dispose();
    _trackingSub.close();
    super.dispose();
  }

  Future<void> _loadDriverIcon() async {
    if (_driverIcon != null || _loadingDriverIcon) return;
    _loadingDriverIcon = true;
    try {
      final configuration = createLocalImageConfiguration(
        context,
        size: const Size(96, 96),
      );
      final icon = await BitmapDescriptor.fromAssetImage(
        configuration,
        'assets/rider.png',
      );
      if (!mounted) return;
      setState(() {
        _driverIcon = icon;
      });
      if (_latestTracking != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _latestTracking != null) {
            _updateMap(_latestTracking!);
          }
        });
      }
    } catch (_) {
      // Fallback to default marker if loading fails.
    } finally {
      _loadingDriverIcon = false;
    }
  }

  Future<void> _loadShopIcon() async {
    if (_shopIcon != null || _loadingShopIcon) return;
    _loadingShopIcon = true;
    try {
      final configuration = createLocalImageConfiguration(
        context,
        size: const Size(70, 70),
      );
      final icon = await BitmapDescriptor.fromAssetImage(
        configuration,
        'assets/shop.png',
      );
      if (!mounted) return;
      setState(() {
        _shopIcon = icon;
      });
      if (_latestTracking != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _latestTracking != null) {
            _updateMap(_latestTracking!);
          }
        });
      }
    } catch (_) {
      // Fallback to default marker if loading fails.
    } finally {
      _loadingShopIcon = false;
    }
  }

  void _updateMap(OrderTracking tracking) {
    if (!mounted) return;

    final markers = <Marker>{};
    final polylines = <Polyline>{};

    final previousDriver = _driverLatLng;
    _driverLatLng = _toLatLng(tracking.driver.currentLocation);
    _customerLatLng = _toLatLng(tracking.customerLocation);
    _shopLatLng = _toLatLng(tracking.shopLocation);

    if (previousDriver != null && _driverLatLng != null) {
      final moved = _hasMovedForHeading(_driverLatLng!, previousDriver);
      if (moved) {
        _driverHeading = _calculateBearing(previousDriver, _driverLatLng!);
      }
    }

    if (_driverLatLng != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('driver'),
          position: _driverLatLng!,
          infoWindow:
              InfoWindow(title: tracking.driver.name ?? 'Delivery Partner'),
          icon: _driverIcon ??
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
          rotation: _driverHeading ?? 0,
          flat: true,
          anchor: const Offset(0.5, 0.5),
        ),
      );
    }

    if (_customerLatLng != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('customer'),
          position: _customerLatLng!,
          infoWindow: const InfoWindow(title: 'Delivery Address'),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        ),
      );
    }

    if (_shopLatLng != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('shop'),
          position: _shopLatLng!,
          infoWindow: const InfoWindow(title: 'Store'),
          icon: _shopIcon ??
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
        ),
      );
    }

    if (_routePolyline != null) {
      polylines.add(_routePolyline!);
    } else {
      final driver = _driverLatLng;
      final shop = _shopLatLng;
      final customer = _customerLatLng;

      if (driver != null && shop != null) {
        polylines.add(
          Polyline(
            polylineId: const PolylineId('driver_to_shop_fallback'),
            points: [driver, shop],
            color: Colors.blueAccent,
            width: 5,
            startCap: Cap.roundCap,
            endCap: Cap.roundCap,
          ),
        );
      }

      if (shop != null && customer != null) {
        polylines.add(
          Polyline(
            polylineId: const PolylineId('shop_to_customer_fallback'),
            points: [shop, customer],
            color: Colors.redAccent,
            width: 5,
            startCap: Cap.roundCap,
            endCap: Cap.roundCap,
          ),
        );
      } else if (driver != null && customer != null) {
        polylines.add(
          Polyline(
            polylineId: const PolylineId('driver_to_customer_fallback'),
            points: [driver, customer],
            color: Colors.redAccent,
            width: 5,
            startCap: Cap.roundCap,
            endCap: Cap.roundCap,
          ),
        );
      }
    }

    setState(() {
      _markers = Set<Marker>.of(markers);
      _polylines = Set<Polyline>.of(polylines);
      _latestTracking = tracking;
      _fallbackDistanceKm = _computeFallbackDistanceKm();
    });

    _maybeFetchRoute();
    if (_followDriver && _driverLatLng != null) {
      _animateToDriver();
    } else {
      _fitBounds();
    }
  }

  LatLng? _toLatLng(dynamic location) {
    if (location is DriverLocationPoint) {
      if (location.latitude == null || location.longitude == null) return null;
      if (_isInvalidCoordinate(location.latitude!, location.longitude!)) {
        return null;
      }
      if (_shopLatLng != null &&
          (location.latitude! - _shopLatLng!.latitude).abs() <= 0.00001 &&
          (location.longitude! - _shopLatLng!.longitude).abs() <= 0.00001) {
        return LatLng(_shopLatLng!.latitude, _shopLatLng!.longitude);
      }
      return LatLng(location.latitude!, location.longitude!);
    }
    if (location is LatLngPoint) {
      if (location.latitude == null || location.longitude == null) return null;
      if (_isInvalidCoordinate(location.latitude!, location.longitude!)) {
        return null;
      }
      if (_shopLatLng != null &&
          (location.latitude! - _shopLatLng!.latitude).abs() <= 0.00001 &&
          (location.longitude! - _shopLatLng!.longitude).abs() <= 0.00001) {
        return LatLng(_shopLatLng!.latitude, _shopLatLng!.longitude);
      }
      return LatLng(location.latitude!, location.longitude!);
    }
    return null;
  }

  bool _isInvalidCoordinate(double latitude, double longitude) {
    const epsilon = 0.00001;
    return latitude.abs() < epsilon && longitude.abs() < epsilon;
  }

  void _fitBounds() {
    final controller = _mapController;
    if (controller == null) return;

    final points = <LatLng>[];
    if (_driverLatLng != null) points.add(_driverLatLng!);
    if (_customerLatLng != null) points.add(_customerLatLng!);
    if (_shopLatLng != null) points.add(_shopLatLng!);

    if (points.isEmpty) return;

    if (points.length == 1) {
      controller.animateCamera(CameraUpdate.newLatLngZoom(points.first, 15));
      return;
    }

    final bounds = _boundsFromLatLngList(points);
    controller.animateCamera(CameraUpdate.newLatLngBounds(bounds, 80));
  }

  LatLngBounds _boundsFromLatLngList(List<LatLng> list) {
    double? x0;
    double? x1;
    double? y0;
    double? y1;

    for (final latLng in list) {
      if (x0 == null) {
        x0 = x1 = latLng.latitude;
        y0 = y1 = latLng.longitude;
      } else {
        if (latLng.latitude > x1!) x1 = latLng.latitude;
        if (latLng.latitude < x0) x0 = latLng.latitude;
        if (latLng.longitude > y1!) y1 = latLng.longitude;
        if (latLng.longitude < y0!) y0 = latLng.longitude;
      }
    }

    return LatLngBounds(
      southwest: LatLng(x0! - 0.0005, y0! - 0.0005),
      northeast: LatLng(x1! + 0.0005, y1! + 0.0005),
    );
  }

  void _animateToDriver() {
    final controller = _mapController;
    final target = _driverLatLng;
    if (controller == null || target == null) return;

    controller.animateCamera(
      CameraUpdate.newLatLngZoom(target, 16),
    );
  }

  void _maybeFetchRoute() {
    final driver = _driverLatLng;
    final customer = _customerLatLng;
    final shop = _shopLatLng;

    if (driver == null || customer == null) {
      if (_routePolyline != null) {
        setState(() {
          _routePolyline = null;
          _lastRouteDriver = null;
          _lastRouteCustomer = null;
          _lastRouteShop = null;
          _routeDistanceKm = null;
        });
      }
      return;
    }

    if (AppConstants.googleMapsApiKey.isEmpty) {
      return;
    }

    if (_isFetchingRoute) return;

    final hasRoute = _routePolyline != null;
    final driverChanged = _hasMovedForRoute(driver, _lastRouteDriver);
    final customerChanged =
        _hasMovedForRoute(customer, _lastRouteCustomer);
    final shopChanged = shop != null
        ? _hasMovedForRoute(shop, _lastRouteShop)
        : false;

    if (!hasRoute || driverChanged || customerChanged || shopChanged) {
      if (driverChanged || customerChanged || shopChanged) {
        setState(() {
          _routePolyline = null;
          _lastRouteDriver = null;
          _lastRouteCustomer = null;
          _lastRouteShop = null;
          _routeDistanceKm = null;
        });
      }
      _fetchRoute(driver, customer, waypoint: shop);
    }
  }

  bool _hasMovedForRoute(LatLng current, LatLng? previous) {
    if (previous == null) return true;
    const threshold = 0.0003; // Roughly ~30m
    return (current.latitude - previous.latitude).abs() > threshold ||
        (current.longitude - previous.longitude).abs() > threshold;
  }

  bool _hasMovedForHeading(LatLng current, LatLng previous) {
    const threshold = 0.00005; // ~5m for smoother rotations
    return (current.latitude - previous.latitude).abs() > threshold ||
        (current.longitude - previous.longitude).abs() > threshold;
  }

  double _calculateBearing(LatLng from, LatLng to) {
    final lat1 = _degreesToRadians(from.latitude);
    final lat2 = _degreesToRadians(to.latitude);
    final deltaLng = _degreesToRadians(to.longitude - from.longitude);

    final y = math.sin(deltaLng) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(deltaLng);
    final bearing = math.atan2(y, x);
    final bearingDegrees = (_radiansToDegrees(bearing) + 360) % 360;
    return bearingDegrees;
  }

  double _degreesToRadians(double degrees) => degrees * math.pi / 180.0;

  double _radiansToDegrees(double radians) => radians * 180.0 / math.pi;

  Future<void> _fetchRoute(
    LatLng origin,
    LatLng destination, {
    LatLng? waypoint,
  }) async {
    _isFetchingRoute = true;
    try {
      final response = await _directionsDio.get(
        'https://maps.googleapis.com/maps/api/directions/json',
        queryParameters: <String, String>{
          'origin': '${origin.latitude},${origin.longitude}',
          'destination': '${destination.latitude},${destination.longitude}',
          'mode': 'driving',
          if (waypoint != null)
            'waypoints': 'via:${waypoint.latitude},${waypoint.longitude}',
          'key': AppConstants.googleMapsApiKey,
        },
      );

      final data = response.data as Map<String, dynamic>;
      final routes = data['routes'] as List<dynamic>?;
      if (routes == null || routes.isEmpty) {
        return;
      }

      final overview = routes.first['overview_polyline'] as Map<String, dynamic>?;
      final encoded = overview?['points'] as String?;
      if (encoded == null) {
        return;
      }

      final points = _decodePolyline(encoded);
      if (points.isEmpty) return;

      if (!mounted) return;
      final polyline = Polyline(
        polylineId: const PolylineId('driver_route'),
        points: points,
        color: Colors.redAccent,
        width: 6,
        startCap: Cap.roundCap,
        endCap: Cap.roundCap,
        geodesic: true,
      );

      setState(() {
        _routePolyline = polyline;
        _lastRouteDriver = origin;
        _lastRouteCustomer = destination;
        _lastRouteShop = waypoint;
        _routeDistanceKm = _calculatePolylineDistanceKm(points);
      });

      if (_latestTracking != null) {
        _updateMap(_latestTracking!);
      }
    } catch (_) {
      // Ignore failures; fallback straight line will remain.
    } finally {
      _isFetchingRoute = false;
    }
  }

  double? _computeFallbackDistanceKm() {
    final driver = _driverLatLng;
    final shop = _shopLatLng;
    final customer = _customerLatLng;

    if (driver != null && shop != null && customer != null) {
      return _distanceBetweenKm(driver, shop) + _distanceBetweenKm(shop, customer);
    }

    if (driver != null && customer != null) {
      return _distanceBetweenKm(driver, customer);
    }

    if (shop != null && customer != null) {
      return _distanceBetweenKm(shop, customer);
    }

    return null;
  }

  double _distanceBetweenKm(LatLng a, LatLng b) {
    const earthRadiusKm = 6371.0;
    final dLat = _degreesToRadians(b.latitude - a.latitude);
    final dLon = _degreesToRadians(b.longitude - a.longitude);
    final lat1 = _degreesToRadians(a.latitude);
    final lat2 = _degreesToRadians(b.latitude);

    final sinDLat = math.sin(dLat / 2);
    final sinDLon = math.sin(dLon / 2);

    final haversine = sinDLat * sinDLat +
        math.cos(lat1) * math.cos(lat2) * sinDLon * sinDLon;
    final c = 2 * math.atan2(math.sqrt(haversine), math.sqrt(1 - haversine));
    return earthRadiusKm * c;
  }

  double _calculatePolylineDistanceKm(List<LatLng> points) {
    if (points.length < 2) return 0;
    double distance = 0;
    for (var i = 1; i < points.length; i++) {
      distance += _distanceBetweenKm(points[i - 1], points[i]);
    }
    return distance;
  }

  List<LatLng> _decodePolyline(String encoded) {
    final List<LatLng> points = <LatLng>[];
    int index = 0;
    int lat = 0;
    int lng = 0;

    while (index < encoded.length) {
      int b;
      int shift = 0;
      int result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20 && index < encoded.length);
      final dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20 && index < encoded.length);
      final dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      points.add(
        LatLng(lat / 1E5, lng / 1E5),
      );
    }
    return points;
  }

  @override
  Widget build(BuildContext context) {
    final trackingState =
        ref.watch(orderTrackingControllerProvider(widget.orderId));

    final OrderTracking? tracking =
        trackingState.whenOrNull(data: (value) => value) ?? _latestTracking;
    final hasMapData = tracking != null && _markers.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Track Delivery'),
      ),
      body: Builder(
        builder: (context) {
          if (trackingState.isLoading && !hasMapData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!hasMapData) {
            final message = trackingState.whenOrNull(error: (error, _) => error.toString()) ??
                'Unable to load tracking information.';
            return Center(child: Text(message));
          }

          return Stack(
            children: [
              GoogleMap(
                initialCameraPosition: const CameraPosition(
                  target: LatLng(20.5937, 78.9629),
                  zoom: 5,
                ),
                markers: _markers,
                polylines: _polylines,
                onMapCreated: (controller) {
                  _mapController = controller;
                  _fitBounds();
                },
                myLocationEnabled: false,
                myLocationButtonEnabled: false,
                compassEnabled: true,
                zoomControlsEnabled: false,
              ),
              Positioned(
                top: 16,
                left: 16,
                right: 16,
                child: _TrackingInfoPanel(
                  tracking: tracking,
                  distanceKm: _routeDistanceKm ?? _fallbackDistanceKm,
                ),
              ),
              if (trackingState.hasError)
                Positioned(
                  top: 16,
                  left: 16,
                  right: 16,
                  child: _MapErrorBanner(
                    message: trackingState.whenOrNull(error: (error, _) => error.toString()) ??
                        'Unable to refresh delivery location.',
                  ),
                ),
            ],
          );
        },
      ),
      floatingActionButton: _markers.isEmpty
          ? null
          : FloatingActionButton(
              onPressed: () {
                setState(() {
                  _followDriver = !_followDriver;
                });
                if (_followDriver) {
                  _animateToDriver();
                } else {
                  _fitBounds();
                }
              },
              tooltip: _followDriver
                  ? 'Stop following driver'
                  : 'Follow driver',
              child:
                  Icon(_followDriver ? Icons.navigation : Icons.my_location),
            ),
    );
  }
}

class _TrackingInfoPanel extends StatelessWidget {
  const _TrackingInfoPanel({
    required this.tracking,
    required this.distanceKm,
  });

  final OrderTracking tracking;
  final double? distanceKm;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final eta = tracking.etaMinutes != null
        ? '${tracking.etaMinutes} min'
        : 'Calculating';
    final arrival = tracking.estimatedArrivalAt != null
        ? DateFormat('hh:mm a').format(tracking.estimatedArrivalAt!.toLocal())
        : null;
    final distance = distanceKm != null
        ? '${distanceKm!.toStringAsFixed(1)} km away'
        : null;

    return Material(
      elevation: 4,
      borderRadius: BorderRadius.circular(16),
      color: theme.colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: tracking.isTrackingActive
                        ? Colors.green.shade100
                        : Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    tracking.delivered
                        ? 'Delivered'
                        : tracking.isTrackingActive
                            ? 'Live'
                            : 'Waiting',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: tracking.delivered
                          ? Colors.green.shade800
                          : tracking.isTrackingActive
                              ? Colors.green.shade800
                              : Colors.grey.shade700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _statusText(tracking),
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.timer, size: 20, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text('ETA: $eta', style: theme.textTheme.bodyMedium),
                if (arrival != null) ...[
                  const SizedBox(width: 12),
                  Text('~ $arrival', style: theme.textTheme.bodyMedium),
                ],
              ],
            ),
            if (distance != null) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(Icons.navigation_outlined,
                      size: 20, color: theme.colorScheme.primary),
                  const SizedBox(width: 8),
                  Text(distance, style: theme.textTheme.bodyMedium),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: theme.colorScheme.primary.withOpacity(.12),
                  child: Text(
                    tracking.driver.name?.substring(0, 1).toUpperCase() ?? 'D',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tracking.driver.name ?? 'Delivery Partner',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (tracking.driver.currentLocation.updatedAt != null)
                        Text(
                          'Last updated: ${DateFormat('hh:mm a').format(tracking.driver.currentLocation.updatedAt!.toLocal())}',
                          style: theme.textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _statusText(OrderTracking tracking) {
    if (tracking.delivered) {
      return 'Order delivered';
    }

    final status = tracking.status.toLowerCase();

    if (!tracking.driverAssigned) {
      return 'Assigning delivery partner';
    }

    if (status.contains('on_the_way') || status.contains('on the way')) {
      return 'Delivery partner is on the way';
    }

    if (status.contains('pickup')) {
      return 'Order picked up from the store';
    }

    if (status.contains('processing')) {
      return 'Store is preparing your order';
    }

    return 'Order status: ${tracking.status}';
  }
}

class _MapErrorBanner extends StatelessWidget {
  const _MapErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.red.shade600,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
              color: Colors.black26,
              offset: Offset(0, 4),
              blurRadius: 8,
            ),
          ],
        ),
        child: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
