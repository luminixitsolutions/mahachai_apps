import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:Maha_chai/components/ecommerce/custom_button.dart';
import 'package:Maha_chai/config/app_color.dart';
import 'package:Maha_chai/config/app_text_style.dart';
import 'package:Maha_chai/config/theme.dart';
import 'package:Maha_chai/services/common/location_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class MapPickerScreen extends ConsumerStatefulWidget {
  final double? initialLatitude;
  final double? initialLongitude;
  
  const MapPickerScreen({
    super.key,
    this.initialLatitude,
    this.initialLongitude,
  });

  @override
  ConsumerState<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends ConsumerState<MapPickerScreen> {
  GoogleMapController? _mapController;
  LatLng _selectedLocation = const LatLng(19.0760, 72.8777); // Default to Mumbai
  bool _isLoading = true;
  String? _addressText;

  @override
  void initState() {
    super.initState();
    _initializeLocation();
  }

  Future<void> _initializeLocation() async {
    if (widget.initialLatitude != null && widget.initialLongitude != null) {
      setState(() {
        _selectedLocation = LatLng(
          widget.initialLatitude!,
          widget.initialLongitude!,
        );
        _isLoading = false;
      });
      _getAddressFromLocation(_selectedLocation);
    } else {
      // Get current location
      final position = await LocationService.getCurrentLocation();
      if (position != null) {
        setState(() {
          _selectedLocation = LatLng(position.latitude, position.longitude);
          _isLoading = false;
        });
        _getAddressFromLocation(_selectedLocation);
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _getAddressFromLocation(LatLng location) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        location.latitude,
        location.longitude,
      );
      
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        String address = '';
        if (place.street != null && place.street!.isNotEmpty) {
          address += place.street!;
        }
        if (place.subLocality != null && place.subLocality!.isNotEmpty) {
          if (address.isNotEmpty) address += ', ';
          address += place.subLocality!;
        }
        if (place.locality != null && place.locality!.isNotEmpty) {
          if (address.isNotEmpty) address += ', ';
          address += place.locality!;
        }
        if (place.postalCode != null && place.postalCode!.isNotEmpty) {
          if (address.isNotEmpty) address += ' - ';
          address += place.postalCode!;
        }
        
        setState(() {
          _addressText = address.isNotEmpty ? address : 'Location selected';
        });
      }
    } catch (e) {
      setState(() {
        _addressText = 'Location: ${location.latitude.toStringAsFixed(6)}, ${location.longitude.toStringAsFixed(6)}';
      });
    }
  }

  void _onMapTap(LatLng location) {
    setState(() {
      _selectedLocation = location;
    });
    _getAddressFromLocation(location);
    
    // Animate camera to tapped location
    _mapController?.animateCamera(
      CameraUpdate.newLatLng(location),
    );
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
  }

  void _onCurrentLocationTap() async {
    final position = await LocationService.getCurrentLocation();
    if (position != null) {
      final location = LatLng(position.latitude, position.longitude);
      setState(() {
        _selectedLocation = location;
      });
      _getAddressFromLocation(location);
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(location, 16),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Location'),
        surfaceTintColor: Theme.of(context).scaffoldBackgroundColor,
      ),
      body: Stack(
        children: [
          if (_isLoading)
            const Center(child: CircularProgressIndicator())
          else
            GoogleMap(
              initialCameraPosition: CameraPosition(
                target: _selectedLocation,
                zoom: 16,
              ),
              onMapCreated: _onMapCreated,
              onTap: _onMapTap,
              myLocationEnabled: true,
              myLocationButtonEnabled: false,
              markers: {
                Marker(
                  markerId: const MarkerId('selected_location'),
                  position: _selectedLocation,
                  draggable: true,
                  onDragEnd: (LatLng newPosition) {
                    setState(() {
                      _selectedLocation = newPosition;
                    });
                    _getAddressFromLocation(newPosition);
                  },
                ),
              },
            ),
          // Current location button
          Positioned(
            top: 20.h,
            right: 20.w,
            child: FloatingActionButton(
              mini: true,
              backgroundColor: colors(context).primaryColor,
              onPressed: _onCurrentLocationTap,
              child: Icon(
                Icons.my_location,
                color: colors(context).light,
              ),
            ),
          ),
          // Address display and confirm button
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.all(20.w),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_addressText != null)
                    Container(
                      padding: EdgeInsets.all(12.w),
                      decoration: BoxDecoration(
                        color: colors(context).accentColor,
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.location_on,
                            color: colors(context).primaryColor,
                            size: 20.sp,
                          ),
                          Gap(8.w),
                          Expanded(
                            child: Text(
                              _addressText!,
                              style: AppTextStyle(context).bodyText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  Gap(12.h),
                  CustomButton(
                    buttonText: 'Confirm Location',
                    onPressed: () {
                      Navigator.pop(
                        context,
                        {
                          'latitude': _selectedLocation.latitude,
                          'longitude': _selectedLocation.longitude,
                          'address': _addressText ?? '',
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }
}

