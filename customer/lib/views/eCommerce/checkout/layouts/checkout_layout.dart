import 'package:flutter/material.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:gap/gap.dart';
import 'package:Maha_chai/components/ecommerce/confirmation_dialog.dart';
import 'package:Maha_chai/components/ecommerce/custom_button.dart';
import 'package:Maha_chai/config/app_color.dart';
import 'package:Maha_chai/config/app_constants.dart';
import 'package:Maha_chai/config/app_text_style.dart';
import 'package:Maha_chai/config/theme.dart';
import 'package:Maha_chai/controllers/common/master_controller.dart';
import 'package:Maha_chai/controllers/common/other_controller.dart';
import 'package:Maha_chai/controllers/eCommerce/cart/cart_controller.dart';
import 'package:Maha_chai/controllers/eCommerce/address/address_controller.dart';
import 'package:Maha_chai/controllers/eCommerce/order/order_controller.dart';
import 'package:Maha_chai/controllers/eCommerce/shop/nearest_shop_controller.dart';
import 'package:Maha_chai/controllers/misc/misc_controller.dart';
import 'package:Maha_chai/gen/assets.gen.dart';
import 'package:Maha_chai/generated/l10n.dart';
import 'package:Maha_chai/models/eCommerce/address/add_address.dart';
import 'package:Maha_chai/models/eCommerce/order/order_place_model.dart';
import 'package:Maha_chai/routes.dart';
import 'package:Maha_chai/services/common/hive_service_provider.dart';
import 'package:Maha_chai/utils/context_less_navigation.dart';
import 'package:Maha_chai/utils/global_function.dart';
import 'package:Maha_chai/views/common/authentication/layouts/confirm_otp_layout.dart';
import 'package:Maha_chai/views/eCommerce/checkout/components/add_address_button.dart';
import 'package:Maha_chai/views/eCommerce/checkout/components/address_card.dart';
import 'package:Maha_chai/views/eCommerce/checkout/components/address_modal_bottom_sheet.dart';
import 'package:Maha_chai/views/eCommerce/checkout/components/build_payment_card.dart';
import 'package:Maha_chai/views/eCommerce/checkout/components/order_placed_dialog.dart';
import 'package:Maha_chai/views/eCommerce/checkout/components/pay_card.dart';
import 'package:Maha_chai/views/eCommerce/checkout/layouts/web_payment_page.dart';
import 'package:shimmer/shimmer.dart';

class EcommerceCheckoutLayout extends ConsumerStatefulWidget {
  final bool? isBuyNow;
  final double payableAmount;
  final String? couponCode;

  const EcommerceCheckoutLayout({
    super.key,
    required this.payableAmount,
    required this.couponCode,
    this.isBuyNow = false,
  });

  @override
  ConsumerState<EcommerceCheckoutLayout> createState() =>
      _EcommerceCheckoutLayoutState();
}

class _EcommerceCheckoutLayoutState
    extends ConsumerState<EcommerceCheckoutLayout> with WidgetsBindingObserver {
  final TextEditingController additionalTextEditingController =
      TextEditingController();
  PaymentType selectedPaymentType = PaymentType.none;
  // String selectedPayment = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      init();
      ref.refresh(profileInfoControllerProvider);
    });
  }
  
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
  
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Refresh address when app comes back to foreground
      _refreshSelectedAddress();
    }
  }

  void init() {
    ref.watch(hiveServiceProvider).getDefaultAddress().then((address) async {
      if (address != null) {
        // If address from Hive doesn't have coordinates, fetch from API
        if (address.latitude == null || address.longitude == null || 
            address.latitude!.isEmpty || address.longitude!.isEmpty) {
          debugPrint('Checkout: Address from Hive missing coordinates, fetching from API');
          // Fetch address list from API to get coordinates
          await ref.read(addressControllerProvider.notifier).getAddress();
          final addressList = ref.read(addressControllerProvider.notifier).addressList;
          final updatedAddress = addressList.firstWhere(
            (addr) => addr.addressId == address.addressId,
            orElse: () => address,
          );
          ref.read(selectedDeliveryAddress.notifier).state = updatedAddress;
          _checkNearestShop(updatedAddress);
        } else {
          ref.read(selectedDeliveryAddress.notifier).state = address;
          _checkNearestShop(address);
        }
      }
    });
  }
  
  Future<void> _refreshSelectedAddress() async {
    final selectedAddress = ref.read(selectedDeliveryAddress);
    if (selectedAddress != null) {
      // Refresh address list
      await ref.read(addressControllerProvider.notifier).getAddress();
      final addressList = ref.read(addressControllerProvider.notifier).addressList;
      final updatedAddress = addressList.firstWhere(
        (addr) => addr.addressId == selectedAddress.addressId,
        orElse: () => selectedAddress,
      );
      
      // Check if coordinates changed
      if (updatedAddress.latitude != selectedAddress.latitude || 
          updatedAddress.longitude != selectedAddress.longitude) {
        ref.read(selectedDeliveryAddress.notifier).state = updatedAddress;
        _checkNearestShop(updatedAddress);
      } else {
        // Even if coordinates didn't change, refresh the check
        _checkNearestShop(updatedAddress);
      }
    }
  }

  Future<void> _checkNearestShop(AddAddress address) async {
    if (address.latitude != null && address.longitude != null) {
      final lat = double.tryParse(address.latitude!);
      final lng = double.tryParse(address.longitude!);
      if (lat != null && lng != null && lat != 0.0 && lng != 0.0) {
        debugPrint('Checkout: Checking nearest shop for lat: $lat, lng: $lng');
        debugPrint('Checkout: Calling API: ${AppConstants.getNearestShop}?latitude=$lat&longitude=$lng');
        await ref.read(nearestShopControllerProvider.notifier).checkNearestShop(
              latitude: lat,
              longitude: lng,
            );
      } else {
        debugPrint('Checkout: Invalid coordinates in address (lat: ${address.latitude}, lng: ${address.longitude})');
        // Call with invalid coordinates to trigger error response
        await ref.read(nearestShopControllerProvider.notifier).checkNearestShop(
              latitude: 0.0,
              longitude: 0.0,
            );
      }
    } else {
      debugPrint('Checkout: Address has no coordinates');
      // Call with invalid coordinates to trigger error response
      await ref.read(nearestShopControllerProvider.notifier).checkNearestShop(
            latitude: 0.0,
            longitude: 0.0,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('couponCode: ${widget.couponCode}');
    final masterData = ref.watch(masterControllerProvider.notifier).materModel;
    final selectedAddress = ref.watch(selectedDeliveryAddress);
    final nearestShopState = ref.watch(nearestShopControllerProvider);
    
    // Watch for address list loading state changes - when address is updated, refresh selected address
    ref.listen<bool>(addressControllerProvider, (previous, next) {
      // When address list finishes loading (after update), check if selected address coordinates changed
      if (previous == true && next == false) {
        // Address list just finished loading
        final currentSelected = ref.read(selectedDeliveryAddress);
        if (currentSelected != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final addressList = ref.read(addressControllerProvider.notifier).addressList;
            final updatedAddress = addressList.firstWhere(
              (addr) => addr.addressId == currentSelected.addressId,
              orElse: () => currentSelected,
            );
            
            // If coordinates changed, update selected address and check nearest shop
            if (updatedAddress.latitude != currentSelected.latitude || 
                updatedAddress.longitude != currentSelected.longitude) {
              debugPrint('Checkout: Address coordinates updated from ${currentSelected.latitude},${currentSelected.longitude} to ${updatedAddress.latitude},${updatedAddress.longitude}');
              ref.read(selectedDeliveryAddress.notifier).state = updatedAddress;
              _checkNearestShop(updatedAddress);
            }
          });
        }
      }
    });
    
    // Watch for address changes and check nearest shop
    ref.listen<AddAddress?>(selectedDeliveryAddress, (previous, next) {
      if (next != null) {
        // Check if address changed (different ID) or coordinates changed
        final addressChanged = previous == null || previous.addressId != next.addressId;
        final coordinatesChanged = previous != null && 
            (previous.latitude != next.latitude || previous.longitude != next.longitude);
        
        if (addressChanged || coordinatesChanged) {
          debugPrint('Checkout: Address or coordinates changed, checking nearest shop');
          _checkNearestShop(next);
        }
      }
    });
    
    return Scaffold(
      backgroundColor: colors(context).accentColor,
      appBar: AppBar(
        surfaceTintColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text(S.of(context).checkout),
      ),
      bottomNavigationBar:
          ref.watch(profileInfoControllerProvider).whenOrNull(data: (user) {
        return _buildBottomNavigationBar(
          isProfileVerify: user.accountVerified,
          nearestShopState: nearestShopState,
        );
      }),
      body: Container(
        margin: EdgeInsets.only(top: 10.h),
        color: GlobalFunction.getContainerColor(),
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: 20.w,
          vertical: 8.h,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildAddressWidget(),
              Gap(20.h),
              _buildAdditionalInfoTextField(),
              Gap(20.h),
              _buildNearestShopStatusWidget(),
              Gap(20.h),
              _buildToBePaidWidget(),
              if (selectedPaymentType == PaymentType.online) ...[
                _buildPaymentMethodsWidget()
                // const CircularProgressIndicator(),
              ]
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAddressWidget() {
    return Consumer(builder: (context, ref, _) {
      return Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                S.of(context).deliveryAddress,
                style: AppTextStyle(context).subTitle,
              ),
              ref.watch(selectedDeliveryAddress) != null
                  ? GestureDetector(
                      onTap: () async {
                        final result = await showModalBottomSheet(
                          isScrollControlled: true,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(12.r),
                              topRight: Radius.circular(12.r),
                            ),
                          ),
                          context: context,
                          builder: (context) {
                            return const AddressModalBottomSheet();
                          },
                        );
                        // Refresh address and check nearest shop when modal closes
                        _refreshSelectedAddress();
                      },
                      child: Text(
                        S.of(context).change,
                        style: AppTextStyle(context).bodyTextSmall.copyWith(
                              color: colors(context).primaryColor,
                            ),
                      ),
                    )
                  : const SizedBox()
            ],
          ),
          Gap(10.h),
          ref.watch(selectedDeliveryAddress) != null
              ? AddressCard(
                  address: ref.watch(selectedDeliveryAddress.notifier).state,
                )
              : _buildAddAddressCardWidget(),
        ],
      );
    });
  }

  Widget _buildAddAddressCardWidget() {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 14.w,
        vertical: 14.h,
      ),
      decoration: ShapeDecoration(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10.r),
          side: const BorderSide(color: EcommerceAppColor.offWhite),
        ),
      ),
      child: Row(
        children: [
          SvgPicture.asset(
            Assets.svg.locationPurple,
            width: 20.w,
          ),
          Gap(10.w),
          Expanded(
            child: AddAddressButton(
              onTap: () {
                showModalBottomSheet(
                  isScrollControlled: true,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(12.r),
                      topRight: Radius.circular(12.r),
                    ),
                  ),
                  context: context,
                  builder: (context) {
                    return const AddressModalBottomSheet();
                  },
                );
              },
            ),
          )
        ],
      ),
    );
  }

  Widget _buildNearestShopStatusWidget() {
    final nearestShopState = ref.watch(nearestShopControllerProvider);
    final selectedAddress = ref.watch(selectedDeliveryAddress);
    
    // Don't show anything if no address selected
    if (selectedAddress == null) {
      return const SizedBox.shrink();
    }
    
    // Show loading if checking
    if (nearestShopState.isLoading) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: colors(context).primaryColor!.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(
            color: colors(context).primaryColor!,
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 16.w,
              height: 16.h,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(
                  colors(context).primaryColor!,
                ),
              ),
            ),
            Gap(10.w),
            Text(
              'Checking nearest shop...',
              style: AppTextStyle(context).bodyTextSmall.copyWith(
                    color: colors(context).primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
      );
    }
    
    if (!nearestShopState.canPlaceOrder && nearestShopState.errorMessage != null) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: (colors(context).errorColor ?? EcommerceAppColor.red)
              .withOpacity(0.08),
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(
            color: colors(context).errorColor ?? EcommerceAppColor.red,
          ),
        ),
        child: Text(
          nearestShopState.errorMessage!,
          style: AppTextStyle(context).bodyTextSmall.copyWith(
                color: colors(context).errorColor ?? EcommerceAppColor.red,
                fontWeight: FontWeight.w600,
              ),
        ),
      );
    }
    
    return const SizedBox.shrink();
  }

  Widget _buildAdditionalInfoTextField() {
    return FormBuilderTextField(
      textAlign: TextAlign.start,
      name: 'additionalInfo',
      controller: additionalTextEditingController,
      style: AppTextStyle(context).bodyText.copyWith(
            fontWeight: FontWeight.w600,
          ),
      cursorColor: colors(context).primaryColor,
      maxLines: 5,
      minLines: 3,
      decoration: InputDecoration(
        contentPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16),
        alignLabelWithHint: true,
        hintText: 'Write here any additional info',
        hintStyle: AppTextStyle(context).bodyText.copyWith(
              fontWeight: FontWeight.w500,
              color: colors(context).hintTextColor,
            ),
        floatingLabelStyle: AppTextStyle(context).bodyText.copyWith(
              fontWeight: FontWeight.w400,
              color: colors(context).primaryColor,
            ),
        filled: true,
        fillColor: colors(context).accentColor,
        errorStyle: AppTextStyle(context).bodyTextSmall.copyWith(
              fontWeight: FontWeight.w400,
              color: colors(context).errorColor,
            ),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10.r),
            borderSide: BorderSide.none),
      ),
      keyboardType: TextInputType.text,
      textInputAction: TextInputAction.done,
    );
  }

  Widget _buildToBePaidWidget() {
    final masterData = ref.watch(masterControllerProvider.notifier).materModel;
    bool isCashonDeliveryEnable = masterData.data.cashOnDelivery;
    bool isOnlinePaymentEnable = masterData.data.onlinePayment;
    debugPrint('isCashonDeliveryEnable: $isCashonDeliveryEnable');
    debugPrint('isOnlinePaymentEnable: $isOnlinePaymentEnable');
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            SizedBox(
              child: Row(
                children: [
                  SvgPicture.asset(Assets.svg.receipt),
                  Gap(8.w),
                  Text(
                    S.of(context).toBePaid,
                    style: AppTextStyle(context).subTitle,
                  )
                ],
              ),
            ),
            Text(
              GlobalFunction.price(
                ref: ref,
                price:
                    ref.read(cartSummeryController)['payableAmount'].toString(),
              ),
              style: AppTextStyle(context).subTitle,
            )
          ],
        ),
        Gap(10.h),
        Row(
          children: [
            if (isCashonDeliveryEnable)
              Flexible(
                flex: 1,
                child: PayCard(
                  isActive:
                      selectedPaymentType == PaymentType.cash ? true : false,
                  type: S.of(context).cashOnDelivery,
                  image: Assets.png.cash.image(),
                  onTap: () {
                    if (selectedPaymentType != PaymentType.cash) {
                      setState(() {
                        selectedPaymentType = PaymentType.cash;
                      });
                    }
                  },
                ),
              ),
            Gap(10.w),
            if (isOnlinePaymentEnable)
              Flexible(
                flex: 1,
                child: PayCard(
                  isActive:
                      selectedPaymentType == PaymentType.online ? true : false,
                  type: S.of(context).creditOrDebitCard,
                  image: Assets.png.card.image(),
                  onTap: () {
                    if (selectedPaymentType != PaymentType.online) {
                      setState(() {
                        selectedPaymentType = PaymentType.online;
                      });
                    }
                  },
                ),
              )
          ],
        ),
      ],
    );
  }

  Widget _buildBottomNavigationBar({
    bool? isProfileVerify,
    required NearestShopState nearestShopState,
  }) {
    final masterData = ref.watch(masterControllerProvider.notifier).materModel;
    final orderPlaceAccountVerify = masterData.data.orderPlaceAccountVerify;
    final registerOtpType = masterData.data.registerOtpType;
    debugPrint('registerOtpType: $registerOtpType');
    debugPrint('orderPlaceAccountVerify: $orderPlaceAccountVerify');
    return Container(
      height: orderPlaceAccountVerify == true && isProfileVerify == false
          ? 110.h
          : 76.h,
      color: Theme.of(context).scaffoldBackgroundColor,
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 8.h),
      child: Column(
        children: [
          orderPlaceAccountVerify == true && isProfileVerify == false
              ? Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 4.h,
                  ),
                  decoration: ShapeDecoration(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10.r),
                      side: BorderSide(
                        width: 1.5,
                        color: colors(context).accentColor!,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Shimmer(
                        gradient: LinearGradient(
                          colors: [
                            Colors.deepPurple,
                            Colors.yellow,
                            Colors.red,
                          ],
                          stops: [0.2, 0.5, 0.8],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        child: Text(
                          S.of(context).pleaseVerifyYourAccount,
                          style: AppTextStyle(context).title.copyWith(
                              fontSize: 14.sp, fontWeight: FontWeight.bold),
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          ref
                              .read(hiveServiceProvider)
                              .getUserInfo()
                              .then((userInfo) {
                            if (userInfo != null) {
                              if (registerOtpType == 'email') {
                                if (userInfo.email == null) {
                                  GlobalFunction.showCustomSnackbar(
                                      message:
                                          "Please update your profile with email to verify your account",
                                      isSuccess: false);
                                } else {
                                  context.nav.pushNamed(
                                    Routes.confirmOTP,
                                    arguments: ConfirmOTPScreenArguments(
                                        phoneNumber: userInfo.email!,
                                        isPasswordRecover: false,
                                        isFromCheckoutScreen: true),
                                  );
                                }
                              } else if (registerOtpType == 'phone') {
                                if (userInfo.email == null) {
                                  GlobalFunction.showCustomSnackbar(
                                      message:
                                          "Please update your profile with phone number to verify your account",
                                      isSuccess: false);
                                } else {
                                  context.nav.pushNamed(
                                    Routes.confirmOTP,
                                    arguments: ConfirmOTPScreenArguments(
                                        phoneNumber: userInfo.phone!,
                                        isPasswordRecover: false,
                                        isFromCheckoutScreen: true),
                                  );
                                }
                              }
                            }
                          });
                        },
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 6.w,
                            vertical: 2.h,
                          ),
                          decoration: ShapeDecoration(
                            color:
                                colors(context).primaryColor!.withOpacity(0.1),
                            shape: RoundedRectangleBorder(
                              side: BorderSide(
                                width: 1,
                                color: colors(context).primaryColor!,
                              ),
                              borderRadius: BorderRadius.circular(4.r),
                            ),
                          ),
                          child: Text(
                            S.of(context).verifyNow,
                            style: AppTextStyle(context).bodyTextSmall.copyWith(
                                  color: colors(context).primaryColor,
                                ),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : SizedBox.shrink(),
          Gap(8.h),
          ref.watch(orderControllerProvider)
              ? const Center(child: CircularProgressIndicator())
              : AbsorbPointer(
                  absorbing: selectedPaymentType == PaymentType.none || 
                      (nearestShopState.hasChecked && !nearestShopState.canPlaceOrder),
                  child: CustomButton(
                    buttonColor: (selectedPaymentType == PaymentType.none || 
                        (nearestShopState.hasChecked && !nearestShopState.canPlaceOrder))
                        ? ColorTween(
                            begin: colors(context).primaryColor,
                            end: colors(context).light,
                          ).lerp(0.5)
                        : colors(context).primaryColor,
                    buttonText: S.of(context).placeOrder,
                    onPressed: () {
                      if (isProfileVerify == false &&
                          orderPlaceAccountVerify == true) {
                        GlobalFunction.showCustomSnackbar(
                          message: 'Please verify your account first!',
                          isSuccess: false,
                        );
                      } else if (ref.watch(selectedDeliveryAddress) == null) {
                        GlobalFunction.showCustomSnackbar(
                          message: 'Please add your delivery address!',
                          isSuccess: false,
                        );
                      } else if (!nearestShopState.canPlaceOrder && 
                          nearestShopState.hasChecked) {
                        GlobalFunction.showCustomSnackbar(
                          message: nearestShopState.errorMessage ?? 
                              'No shop found within 5 km. We cannot deliver to your location.',
                          isSuccess: false,
                        );
                      } else if (selectedPaymentType == PaymentType.online &&
                          ref.read(selectedPayment) == '') {
                        GlobalFunction.showCustomSnackbar(
                          message: 'Please select your payment method!',
                          isSuccess: false,
                        );
                      } else {
                        if (selectedPaymentType == PaymentType.cash) {
                          showDialog(
                              context: context,
                              barrierColor:
                                  colors(context).accentColor!.withOpacity(0.8),
                              builder: (context) => ConfirmationDialog(
                                    title: S.of(context).pyment,
                                    des: S.of(context).cashPaymentDes,
                                    confirmButtonText: S.of(context).yes,
                                    cancelButtonText: S.of(context).no,
                                    confirmationButtonColor:
                                        colors(context).primaryColor,
                                    onPressed: () {
                                      context.nav.pop();
                                      _placeOrder();
                                    },
                                  ));
                        } else {
                          _placeOrder();
                        }
                      }
                    },
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethodsWidget() {
    return SizedBox(
      child: ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.only(top: 16.h),
        shrinkWrap: true,
        itemCount: ref
            .read(masterControllerProvider.notifier)
            .materModel
            .data
            .paymentGateways
            .length,
        itemBuilder: (context, index) {
          final paymentMethod = ref
              .read(masterControllerProvider.notifier)
              .materModel
              .data
              .paymentGateways[index];
          return Padding(
            padding: EdgeInsets.only(bottom: 10.h),
            child: PaymentCard(
              onTap: () {
                ref.read(selectedPayment.notifier).state = paymentMethod.name;
              },
              isActive: ref.watch(selectedPayment) == paymentMethod.name,
              paymentGateways: paymentMethod,
            ),
          );
        },
      ),
    );
  }

  void _placeOrder() {
    final OrderPlaceModel order = OrderPlaceModel(
      addressId: ref.watch(selectedDeliveryAddress)!.addressId,
      couponId: widget.couponCode,
      note: additionalTextEditingController.text,
      paymentMethod: selectedPaymentType == PaymentType.online
          ? ref.read(selectedPayment)
          : selectedPaymentType.name,
      shopIds: ref.read(shopIdsProvider).toList(),
      isBuyNow: widget.isBuyNow == true ? 1 : null,
    );
    ref
        .read(orderControllerProvider.notifier)
        .placeOrder(orderPlaceModel: order)
        .then((response) {
      if (response.isSuccess) {
        ref.invalidate(isProfileVefifySuccess);
        ref.read(cartController.notifier).getAllCarts();
        ref.refresh(selectedTabIndexProvider.notifier).state;
        if (response.data != null) {
          if (mounted) {
            context.nav.pushNamedAndRemoveUntil(
              Routes.webPaymentScreen,
              (route) => false,
              arguments: WebPaymentScreenArg(
                paymentUrl: response.data,
                orderId: null,
              ),
            );
          }
        } else {
          if (mounted) {
            showDialog(
              barrierDismissible: false,
              context: context,
              builder: (context) => OrderPlacedDialog(),
            );
          }
        }
      }
    });
  }
}

class OrderNowArguments {
  final int productId;
  final int quantity;
  final String? color;
  final String? size;
  OrderNowArguments({
    required this.productId,
    required this.quantity,
    this.color,
    this.size,
  });
}

enum PaymentType { cash, online, none }
