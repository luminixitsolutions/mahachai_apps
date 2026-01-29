import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:Maha_chai/models/eCommerce/common/common_response.dart';
import 'package:Maha_chai/models/eCommerce/order/add_product_review_model.dart';
import 'package:Maha_chai/models/eCommerce/order/buy_now_order_place.dart';
import 'package:Maha_chai/models/eCommerce/order/order_model.dart';
import 'package:Maha_chai/models/eCommerce/order/order_place_model.dart';
import 'package:Maha_chai/models/eCommerce/order/order_tracking_model.dart';
import 'package:Maha_chai/services/eCommerce/order/order_service.dart';
import 'package:Maha_chai/utils/global_function.dart';
import 'package:Maha_chai/utils/request_handler.dart';

import '../../../models/eCommerce/order/order_details_model.dart';

final orderControllerProvider =
    StateNotifierProvider<OrderController, bool>((ref) => OrderController(ref));

class OrderController extends StateNotifier<bool> {
  final Ref ref;
  OrderController(this.ref) : super(false);

  int? _totalOrder;
  int? get totalOrder => _totalOrder;
  List<OrderModel> _orders = [];
  List<OrderModel> get orders => _orders;

  Future<CommonResponse> placeOrder(
      {required OrderPlaceModel orderPlaceModel}) async {
    try {
      state = true;
      final response = await ref
          .read(orderServiceProvider)
          .placeOrder(orderPlaceModel: orderPlaceModel);
      final String? url = response.data['data']['order_payment_url'];

      state = false;
      return CommonResponse(
        isSuccess: true,
        message: response.data['message'],
        data: url,
      );
    } catch (error) {
      debugPrint(error.toString());
      state = false;
      return CommonResponse(isSuccess: false, message: error.toString());
    }
  }

  Future<CommonResponse> buyNow(
      {required BuyNowOrderPlace orderPlaceModel}) async {
    try {
      state = true;
      final response = await ref
          .read(orderServiceProvider)
          .buyNow(orderPlaceModel: orderPlaceModel);
      final String? url = response.data['data']['order_payment_url'];

      state = false;
      return CommonResponse(
        isSuccess: true,
        message: response.data['message'],
        data: url,
      );
    } catch (error) {
      debugPrint(error.toString());
      state = false;
      return CommonResponse(isSuccess: false, message: error.toString());
    }
  }

  Future<CommonResponse> orderAgain(
      {required int orderId, required String paymentMethod}) async {
    try {
      state = true;
      final response = await ref
          .read(orderServiceProvider)
          .orderAgain(orderId: orderId, paymentMethod: paymentMethod);
      final status = response.statusCode == 200 ? true : false;

      state = false;
      return CommonResponse(
        isSuccess: status,
        message: response.data['message'],
        data: response.data['data']["order_payment_url"],
      );
    } catch (error) {
      debugPrint(error.toString());
      state = false;
      return CommonResponse(isSuccess: false, message: error.toString());
    }
  }

  Future<void> getOrders({
    required String? orderStatus,
    required int page,
    required int perPage,
    required bool isPagination,
  }) async {
    try {
      state = true;
      final response = await ref.read(orderServiceProvider).getOrders(
            orderStatus: orderStatus,
            page: page,
            perPage: perPage,
          );

      _totalOrder = response.data['data']['total'];
      final List<dynamic> ordersData = response.data['data']['orders'];
      List<OrderModel> orders =
          ordersData.map((order) => OrderModel.fromJson(order)).toList();
      if (isPagination) {
        _orders.addAll(orders);
      } else {
        _orders = orders;
      }
      state = false;
    } catch (error) {
      debugPrint(error.toString());
      state = false;
    }
  }

  Future<CommonResponse> cancelOrder({required int orderId}) async {
    try {
      state = true;
      final response =
          await ref.read(orderServiceProvider).cancelOrder(orderId: orderId);
      state = false;
      return CommonResponse(
        isSuccess: true,
        message: response.data['message'],
      );
    } catch (error) {
      debugPrint(error.toString());
      state = false;
      return CommonResponse(isSuccess: false, message: error.toString());
    }
  }

  Future<CommonResponse> addProudctReview(
      {required AddProductReviewModel productReviewModel}) async {
    try {
      state = true;
      final response = await ref
          .read(orderServiceProvider)
          .addProductReview(addProductReviewModel: productReviewModel);
      state = false;
      GlobalFunction.showCustomSnackbar(
          isSuccess: true, message: response.data['message']);
      return CommonResponse(isSuccess: true, message: response.data['message']);
    } catch (error) {
      debugPrint(error.toString());
      state = false;
      return CommonResponse(isSuccess: false, message: error.toString());
    }
  }
}

final orderDetailsControllerProvider = StateNotifierProvider.family
    .autoDispose<OrderDetailsController, AsyncValue<OrderDetails>, int>(
        (ref, shopId) {
  final controller = OrderDetailsController(ref);
  controller.getOrderDetails(orderId: shopId);
  return controller;
});

class OrderDetailsController extends StateNotifier<AsyncValue<OrderDetails>> {
  final Ref ref;

  OrderDetailsController(
    this.ref,
  ) : super(const AsyncValue.loading());

  Future<void> getOrderDetails({required int orderId}) async {
    try {
      final response = await ref
          .read(orderServiceProvider)
          .getOrderDetails(orderId: orderId);
      state = AsyncData(OrderDetails.fromJson(response.data));
    } catch (error, stackTrace) {
      debugPrint(error.toString());
      debugPrint(stackTrace.toString());
      state = AsyncError(
          error is DioException ? ApiInterceptors.handleError(error) : error,
          stackTrace);
    }
  }
}

final orderTrackingControllerProvider = StateNotifierProvider.autoDispose
    .family<OrderTrackingController, AsyncValue<OrderTracking>, int>(
        (ref, orderId) {
  final controller = OrderTrackingController(ref, orderId);
  controller.start();
  return controller;
});

class OrderTrackingController extends StateNotifier<AsyncValue<OrderTracking>> {
  OrderTrackingController(this.ref, this.orderId)
      : super(const AsyncValue.loading());

  final Ref ref;
  final int orderId;
  Timer? _timer;

  void start() {
    _fetch();
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _fetch());
  }

  Future<void> _fetch() async {
    try {
      final response =
          await ref.read(orderServiceProvider).trackOrder(orderId: orderId);
      final tracking = OrderTrackingResponse.fromJson(response.data).tracking;
      state = AsyncData(tracking);
    } catch (error, stackTrace) {
      final wrappedError = error is DioException
          ? ApiInterceptors.handleError(error)
          : error;

      final AsyncValue<OrderTracking> newState =
          AsyncError<OrderTracking>(wrappedError, stackTrace);

      state = state.hasValue ? newState.copyWithPrevious(state) : newState;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
