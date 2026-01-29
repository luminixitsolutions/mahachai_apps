import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:gap/gap.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:Maha_chai/components/ecommerce/confirmation_dialog.dart';
import 'package:Maha_chai/components/ecommerce/custom_button.dart';
import 'package:Maha_chai/config/app_color.dart';
import 'package:Maha_chai/config/app_constants.dart';
import 'package:Maha_chai/config/app_text_style.dart';
import 'package:Maha_chai/config/theme.dart';
import 'package:Maha_chai/controllers/common/master_controller.dart';
import 'package:Maha_chai/controllers/eCommerce/cart/cart_controller.dart';
import 'package:Maha_chai/controllers/eCommerce/message/message_controller.dart';
import 'package:Maha_chai/controllers/eCommerce/shop/nearest_shop_controller.dart';
import 'package:Maha_chai/controllers/misc/misc_controller.dart';
import 'package:Maha_chai/services/common/location_service.dart';
import 'package:Maha_chai/gen/assets.gen.dart';
import 'package:Maha_chai/generated/l10n.dart';
import 'package:Maha_chai/models/eCommerce/cart/cart_product.dart';
import 'package:Maha_chai/models/eCommerce/cart/hive_cart_model.dart';
import 'package:Maha_chai/models/eCommerce/shop_message_model/shop.dart'
    as shop;
import 'package:Maha_chai/routes.dart';
import 'package:Maha_chai/services/common/hive_service_provider.dart';
import 'package:Maha_chai/utils/context_less_navigation.dart';
import 'package:Maha_chai/utils/global_function.dart';
import 'package:Maha_chai/views/eCommerce/my_cart/components/cart_product_card.dart';
import 'package:Maha_chai/views/eCommerce/my_cart/components/voucher_bottom_sheet.dart';
import 'package:Maha_chai/views/eCommerce/products/layouts/product_details_layout.dart';

class EcommerceMyCartLayout extends ConsumerStatefulWidget {
  final bool isRoot;
  final bool isBuynow;
  const EcommerceMyCartLayout({
    super.key,
    required this.isRoot,
    this.isBuynow = false,
  });

  @override
  ConsumerState<EcommerceMyCartLayout> createState() =>
      _EcommerceMyCartLayoutState();
}

class _EcommerceMyCartLayoutState extends ConsumerState<EcommerceMyCartLayout> {
  final TextEditingController promoCodeController = TextEditingController();

  bool isCouponApply = false;
  static const double _minimumOrderAmount = 500.0;
  static const double _freeDeliveryThreshold = 500.0;
  static const double _deliveryChargeBelowThreshold = 50.0;
  @override
  void initState() {
    init();
    super.initState();
  }

  @override
  void dispose() {
    promoCodeController.dispose();
    super.dispose();
  }

  init() {
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      if (ref.watch(cartController).cartItems.isNotEmpty) {
        debugPrint("init: ${ref.watch(cartController).cartItems.length}");
        calculateCartSummery();
        _checkNearestShop();
      }
    });
  }

  Future<void> _checkNearestShop() async {
    debugPrint('_checkNearestShop: Starting location check...');
    final position = await LocationService.getCurrentLocation();
    if (position != null && position.latitude != 0.0 && position.longitude != 0.0) {
      debugPrint('_checkNearestShop: Location obtained - lat: ${position.latitude}, lng: ${position.longitude}');
      await ref.read(nearestShopControllerProvider.notifier).checkNearestShop(
            latitude: position.latitude,
            longitude: position.longitude,
          );
    } else {
      debugPrint('_checkNearestShop: Location not available or invalid');
      // If location is not available, try with a default location that will return error
      // This ensures the API is called and will return proper error message
      await ref.read(nearestShopControllerProvider.notifier).checkNearestShop(
            latitude: 0.0,
            longitude: 0.0,
          );
    }
  }

  void calculateCartSummery() {
    debugPrint('calculateCartSummery');

    ref.read(shopIdsProvider.notifier).addAllShopIds();
    debugPrint(
        "sopids: ${ref.read(shopIdsProvider).toList().toString()} ${promoCodeController.text}}");
    ref.read(cartSummeryController.notifier).calculateCartSummery(
          couponCode: promoCodeController.text,
          shopIds: ref.read(shopIdsProvider).toList(),
        );
  }

  @override
  Widget build(BuildContext context) {
    final cartSummary = ref.watch(cartSummeryController);
    final List<dynamic> vatTaxes =
        (cartSummary['allVatTaxes'] as List?)?.toList() ?? [];
    final double subTotalAmount = _toDouble(cartSummary['totalAmount']);
    final double discountAmount = _toDouble(cartSummary['discount']);
    final double totalGstAmount = _toDouble(cartSummary['orderTaxAmount']);
    final double giftCharge = _toDouble(cartSummary['giftCharge']);
    final double basePayableAmount =
        (subTotalAmount - discountAmount) + totalGstAmount + giftCharge;
    final double deliveryCharge =
        basePayableAmount >= _freeDeliveryThreshold
            ? 0.0
            : _deliveryChargeBelowThreshold;
    final double adjustedPayableAmount =
        basePayableAmount + deliveryCharge;
    final bool meetsMinimumOrderAmount =
        subTotalAmount >= _minimumOrderAmount;
    final bool qualifiesForFreeDelivery =
        deliveryCharge == 0.0;
    final bool hasSelectedShops = ref.watch(shopIdsProvider).isNotEmpty;
    final nearestShopState = ref.watch(nearestShopControllerProvider);
    // Allow checkout even if no shop found - validation will happen in Checkout page
    final bool canCheckout = hasSelectedShops && 
        meetsMinimumOrderAmount;

    String? statusMessage;
    bool isErrorMessage = false;
    
    // Priority: Minimum order amount > Delivery charge messages
    if (!meetsMinimumOrderAmount) {
      statusMessage = S.of(context).minPayableAmountWarning;
      isErrorMessage = true;
    } else if (deliveryCharge > 0) {
      statusMessage = S.of(context).deliveryChargeAppliedMessage;
    } else if (qualifiesForFreeDelivery) {
      statusMessage = S.of(context).deliveryChargeFreeMessage;
    }

    return LoadingWrapperWidget(
      isLoading: ref.watch(cartController).isLoading || nearestShopState.isLoading,
      child: Scaffold(
        appBar: ref.watch(cartController).cartItems.isEmpty
            ? null
            : _buildAppBar(context: context, cartItems: [], isRoot: true),
        backgroundColor: colors(context).accentColor,
        body: ref.watch(cartController).cartItems.isEmpty
            ? Center(child: _buildEmptyCartWidget())
            : Stack(
                children: [
                  SingleChildScrollView(
                    padding: EdgeInsets.only(bottom: 16.h),
                    child: AnimationLimiter(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: AnimationConfiguration.toStaggeredList(
                          duration: const Duration(milliseconds: 375),
                          childAnimationBuilder: (widget) => SlideAnimation(
                            verticalOffset: 50.h,
                            child: FadeInAnimation(child: widget),
                          ),
                          children: [
                            Gap(12.h),
                            Column(
                              children: List.generate(
                                ref.watch(cartController).cartItems.length,
                                (index) => Padding(
                                  padding: EdgeInsets.only(bottom: 16.h),
                                  child: _buildCartProductList(
                                    cartItem: ref
                                        .watch(cartController)
                                        .cartItems[index],
                                  ),
                                ),
                              ),
                            ),
                            _buildPromoCodeApplyWidget(context: context),
                            Gap(12.h),
                          _buildSummaryWidget(
                            context: context,
                            subTotalAmount: subTotalAmount,
                            discountAmount: discountAmount,
                            giftCharge: giftCharge,
                            deliveryCharge: deliveryCharge,
                            totalGstAmount: totalGstAmount,
                            adjustedPayableAmount: adjustedPayableAmount,
                            statusMessage: statusMessage,
                            isErrorMessage: isErrorMessage,
                            vatTaxes: vatTaxes,
                          ),
                            Gap(MediaQuery.of(context).size.height / 6.5),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 4.h,
                    left: 0,
                    right: 0,
                    child: _buildBottomNavigationBar(
                      context: context,
                      adjustedPayableAmount: adjustedPayableAmount,
                      canCheckout: canCheckout,
                      statusMessage: statusMessage,
                      isErrorMessage: isErrorMessage,
                    ),
                  )
                ],
              ),
      ),
    );
  }

  Widget _buildEmptyCartWidget() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Assets.png.emptyCart.image(width: 200.w),
          Gap(34.h),
          Text(
            S.of(context).yourCartIsEmpty,
            style: AppTextStyle(context)
                .subTitle
                .copyWith(color: EcommerceAppColor.gray),
          ),
          Gap(30.h),
          _buildShoppingButton(),
        ],
      ),
    );
  }

  Widget _buildShoppingButton() {
    return Material(
      borderRadius: BorderRadius.circular(50.r),
      child: InkWell(
        borderRadius: BorderRadius.circular(50.r),
        onTap: () {
          if (widget.isRoot) {
            ref.read(bottomTabControllerProvider).jumpToPage(0);
            ref.read(selectedTabIndexProvider.notifier).state = 0;
          } else {
            context.nav.pushNamedAndRemoveUntil(
                Routes.getCoreRouteName(AppConstants.appServiceName),
                (route) => false);
          }
        },
        child: Container(
          width: double.infinity,
          height: 50.h,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(50.r),
            border: Border.all(color: EcommerceAppColor.primary),
          ),
          child: Center(
            child: Text(
              S.of(context).continueShopping,
              style: AppTextStyle(context)
                  .buttonText
                  .copyWith(color: EcommerceAppColor.primary),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCartProductList({
    required CartItem cartItem,
  }) {
    return Container(
      color: GlobalFunction.getContainerColor(),
      padding: EdgeInsets.symmetric(horizontal: 16.w).copyWith(top: 8.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Visibility(
            visible: checkMultivendor(),
            child: Row(
              children: [
                Checkbox(
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  activeColor: colors(context).primaryColor,
                  value: ref.watch(shopIdsProvider).contains(cartItem.shopId),
                  onChanged: (v) {
                    ref
                        .read(shopIdsProvider.notifier)
                        .toggleShopId(cartItem.shopId);
                    ref
                        .read(cartSummeryController.notifier)
                        .calculateCartSummery(
                          couponCode: promoCodeController.text,
                          shopIds: ref.read(shopIdsProvider).toList(),
                        );
                  },
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6.r),
                  ),
                ),
                Expanded(
                  child: Text(
                    cartItem.shopName,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle(context)
                        .bodyText
                        .copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                GestureDetector(
                  onTap: () async {
                    final saveUser =
                        await ref.read(hiveServiceProvider).getUserInfo();
                    final shopModel = shop.Shop(
                      id: cartItem.shopId,
                      logo: cartItem.shopLogo,
                      name: cartItem.shopName,
                    );

                    ref
                        .read(storeMessageControllerProvider.notifier)
                        .storeMessage(
                          shopId: cartItem.shopId,
                          userId: saveUser!.id!,

                          // productId: productDetails.product.id,
                        );

                    context.nav.pushNamed(
                      Routes.getChatViewRouteName(AppConstants.appServiceName),
                      arguments: shopModel,
                    );
                  },
                  child: Container(
                    padding: EdgeInsets.all(6.r),
                    decoration: BoxDecoration(
                      color: colors(context).primaryColor!.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: SvgPicture.asset(
                      Assets.svg.message,
                      color: colors(context).primaryColor,
                      // width: 16.w,
                      // height: 16.h,
                    ),
                  ),
                )
              ],
            ),
          ),
          Visibility(
            visible: checkMultivendor(),
            child: Gap(8.h),
          ),
          Visibility(
            visible: checkMultivendor(),
            child: Divider(
              height: 5.h,
              thickness: 2,
              color: colors(context).accentColor,
            ),
          ),
          ListView.builder(
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            itemCount: cartItem.cartProduct.length,
            itemBuilder: (context, index) => CartProductCard(
              product: cartItem.cartProduct[index],
              hasGift: cartItem.hasGift,
              increment: () async {
                if (!checkMultivendor()) {
                  await ref
                      .read(cartController.notifier)
                      .increment(productId: cartItem.cartProduct[index].id);
                  calculateCartSummery();
                } else {
                  if (ref.read(shopIdsProvider).isNotEmpty) {
                    final value = ref.refresh(shopIdsProvider);
                    final summery = ref.refresh(cartSummeryController.notifier);
                    debugPrint(value.toString());
                    debugPrint(summery.toString());
                  }
                  await ref
                      .read(cartController.notifier)
                      .increment(productId: cartItem.cartProduct[index].id);
                  calculateCartSummery();
                }
              },
              decrement: () async {
                // Check if quantity is at or below minimum before allowing decrement
                final product = cartItem.cartProduct[index];
                if (product.minOrderQuantity != null && 
                    product.quantity <= product.minOrderQuantity!) {
                  GlobalFunction.showCustomSnackbar(
                    message: 'Minimum order quantity is ${product.minOrderQuantity}. You cannot reduce the quantity below this.',
                    isSuccess: false,
                  );
                  return;
                }
                
                if (!checkMultivendor()) {
                  await ref
                      .read(cartController.notifier)
                      .decrement(productId: cartItem.cartProduct[index].id);
                  calculateCartSummery();
                } else {
                  if (ref.read(shopIdsProvider).isNotEmpty) {
                    final value = ref.refresh(shopIdsProvider);
                    final summery = ref.refresh(cartSummeryController.notifier);
                    debugPrint(value.toString());
                    debugPrint(summery.toString());
                  }
                  await ref
                      .read(cartController.notifier)
                      .decrement(productId: cartItem.cartProduct[index].id);
                  calculateCartSummery();
                }
              },
              onDelete: () async {
                // Show confirmation dialog before deleting
                showDialog(
                  context: context,
                  barrierColor: colors(context).accentColor!.withOpacity(0.8),
                  builder: (context) => ConfirmationDialog(
                    title: 'Remove Product',
                    des: 'Are you sure you want to remove ${cartItem.cartProduct[index].name} from your cart?',
                    confirmButtonText: 'Yes, Remove',
                    cancelButtonText: 'Cancel',
                    confirmationButtonColor: Colors.red,
                    onPressed: () async {
                      context.nav.pop();
                      if (!checkMultivendor()) {
                        await ref
                            .read(cartController.notifier)
                            .deleteCartProduct(productId: cartItem.cartProduct[index].id);
                        calculateCartSummery();
                      } else {
                        if (ref.read(shopIdsProvider).isNotEmpty) {
                          ref.refresh(shopIdsProvider);
                          ref.refresh(cartSummeryController.notifier);
                        }
                        await ref
                            .read(cartController.notifier)
                            .deleteCartProduct(productId: cartItem.cartProduct[index].id);
                        calculateCartSummery();
                      }
                    },
                  ),
                );
              },
            ),
          ),
          Gap(8.h),
          Visibility(
            visible: checkMultivendor(),
            child: _buildVoucherWidget(
              context: context,
              shopId: cartItem.shopId,
              shopName: cartItem.shopName,
            ),
          ),
          Visibility(visible: checkMultivendor(), child: Gap(8.h)),
          Visibility(
            visible: checkMultivendor(),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(
                40,
                (index) => Container(
                  margin: EdgeInsets.symmetric(horizontal: 2.w),
                  width: 3.w,
                  height: 2.h,
                  color: EcommerceAppColor.lightGray,
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildVoucherWidget({
    required BuildContext context,
    required int shopId,
    required String shopName,
  }) {
    return GestureDetector(
      onTap: () {
        showModalBottomSheet(
          isScrollControlled: false,
          backgroundColor: GlobalFunction.getContainerColor(),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(12.r),
              topRight: Radius.circular(12.r),
            ),
          ),
          context: context,
          builder: (context) {
            return VoucherBottomSheet(
              shopId: shopId,
              shopName: shopName,
            );
          },
        );
      },
      child: Row(
        children: [
          SvgPicture.asset(
            Assets.svg.ticket,
            height: 30.h,
            width: 30.w,
          ),
          Gap(10.w),
          Text(
            S.of(context).storeVoucher,
            style: AppTextStyle(context).bodyTextSmall,
          ),
          const Spacer(),
          Icon(
            Icons.arrow_forward_ios,
            size: 18.sp,
            color: colors(context).bodyTextSmallColor,
          )
        ],
      ),
    );
  }

  AppBar _buildAppBar(
      {required BuildContext context,
      required List<HiveCartModel> cartItems,
      required bool isRoot}) {
    return AppBar(
      elevation: 0,
      leading: !isRoot
          ? IconButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              icon: const Icon(Icons.arrow_back),
            )
          : null,
      title: Text(
        S.of(context).myCart,
        style: AppTextStyle(context).appBarText,
      ),
      actions: [
        Visibility(
          visible: checkMultivendor(),
          child: Row(
            children: [
              Text(
                S.of(context).all,
                style: AppTextStyle(context).bodyText.copyWith(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w500,
                    ),
              ),
              Checkbox(
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6.r),
                ),
                activeColor: colors(context).primaryColor,
                value: ref.watch(shopIdsProvider).length ==
                    ref.watch(cartController).cartItems.length,
                onChanged: (v) {
                  ref.read(shopIdsProvider.notifier).toogleAllShopId();
                  ref.read(cartSummeryController.notifier).calculateCartSummery(
                        couponCode: promoCodeController.text,
                        shopIds: ref.read(shopIdsProvider).toList(),
                      );
                },
              ),
              Gap(8.w)
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPromoCodeApplyWidget({required BuildContext context}) {
    return Container(
      color: GlobalFunction.getContainerColor(),
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(
            flex: 3,
            child: _buildPromoTextField(context: context),
          ),
          Gap(10.w),
          Material(
            color: EcommerceAppColor.primary.withOpacity(0.3),
            borderRadius: BorderRadius.circular(10.r),
            child: InkWell(
              borderRadius: BorderRadius.circular(10.r),
              onTap: promoCodeController.text.isEmpty
                  ? null
                  : () {
                      ref
                          .read(cartSummeryController.notifier)
                          .calculateCartSummery(
                            couponCode: promoCodeController.text.trim(),
                            shopIds: ref.read(shopIdsProvider).toList(),
                            showSnackbar: true,
                          );
                    },
              child: Container(
                height: 58.h,
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                decoration: ShapeDecoration(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      ref.watch(cartSummeryController)['applyCoupon']
                          ? S.of(context).applied
                          : S.of(context).apply,
                      style: AppTextStyle(context)
                          .subTitle
                          .copyWith(color: colors(context).primaryColor),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPromoTextField({required BuildContext context}) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(
          color: EcommerceAppColor.primary, // Color of the solid border
          width: 1.5,
        ),
        color: colors(context).accentColor, // Fill color
      ),
      child: FormBuilderTextField(
        // readOnly: ref.watch(cartSummeryController)['applyCoupon'],
        textAlign: TextAlign.start,
        name: 'promoCode',
        controller: promoCodeController,
        style: AppTextStyle(context).bodyText.copyWith(
              fontWeight: FontWeight.w600,
            ),
        cursorColor: colors(context).primaryColor,
        decoration: InputDecoration(
          contentPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16),
          alignLabelWithHint: true,
          hintText: S.of(context).promoCode,
          hintStyle: AppTextStyle(context).bodyText.copyWith(
                fontWeight: FontWeight.w700,
                color: colors(context).hintTextColor,
              ),
          prefixIcon: Padding(
            padding: EdgeInsets.all(8.sp),
            child: SvgPicture.asset(
              colorFilter: ColorFilter.mode(
                  colors(context).primaryColor!, BlendMode.srcIn),
              Assets.svg.cuppon,
            ),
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
            borderSide: BorderSide.none,
          ),
        ),
        keyboardType: TextInputType.text,
        textInputAction: TextInputAction.done,
      ),
    );
  }

  Widget _buildSummaryWidget({
    required BuildContext context,
    required double subTotalAmount,
    required double discountAmount,
    required double giftCharge,
    required double deliveryCharge,
    required double totalGstAmount,
    required double adjustedPayableAmount,
    required String? statusMessage,
    required bool isErrorMessage,
    required List<dynamic> vatTaxes,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
          decoration: ShapeDecoration(
            color: GlobalFunction.getContainerColor(),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10.r),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                S.of(context).orderSummary,
                style: AppTextStyle(context).bodyText.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              Gap(8.h),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
                decoration: ShapeDecoration(
                  color: colors(context).accentColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSummaryRow(
                      context: context,
                      title: S.of(context).subTotal,
                      value: subTotalAmount,
                    ),
                    Gap(10.h),
                    _buildSummaryRow(
                      context: context,
                      title: S.of(context).discount,
                      value: discountAmount,
                      isDiscount: true,
                    ),
                    if (giftCharge > 0) ...[
                      Gap(10.h),
                      _buildSummaryRow(
                        context: context,
                        title: S.of(context).giftCharge,
                        value: giftCharge,
                      ),
                    ],
                    Gap(10.h),
                    _buildSummaryRow(
                      context: context,
                      title: S.of(context).deliveryCharge,
                      value: deliveryCharge,
                    ),
                    Gap(10.h),
                    Text(
                      S
                          .of(context)
                          .orderSummary
                          .replaceAll("Order", S.of(context).vatTax),
                      style: AppTextStyle(context).bodyText.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    Gap(6.h),
                    Column(
                        children: List.generate(vatTaxes.length, (index) {
                      final tax = vatTaxes[index];
                      return _buildSummaryRow(
                        context: context,
                        title: "${tax['name'] ?? ''} (${tax['percentage']}%)",
                        value: double.parse(tax['amount'].toString()),
                      );
                    })),
                    Gap(10.h),
                    _buildSummaryRow(
                      isPayable: true,
                      context: context,
                      title: S.of(context).totalVatTaxAmount,
                      value: totalGstAmount,
                    ),
                    Gap(10.h),
                    const Divider(
                      thickness: 1,
                    ),
                    Gap(5.h),
                    _buildSummaryRow(
                      context: context,
                      title: S.of(context).payableAmount,
                      value: adjustedPayableAmount,
                      isPayable: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (statusMessage != null)
          Container(
            margin: EdgeInsets.only(top: 12.h),
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
            decoration: BoxDecoration(
              color: isErrorMessage
                  ? (colors(context).errorColor ?? EcommerceAppColor.red)
                      .withOpacity(0.08)
                  : (colors(context).primaryColor ?? EcommerceAppColor.primary)
                      .withOpacity(0.08),
              borderRadius: BorderRadius.circular(10.r),
              border: Border.all(
                color: isErrorMessage
                    ? (colors(context).errorColor ?? EcommerceAppColor.red)
                    : (colors(context).primaryColor ?? EcommerceAppColor.primary),
              ),
            ),
            child: Text(
              statusMessage,
              style: AppTextStyle(context).bodyTextSmall.copyWith(
                    color: isErrorMessage
                        ? (colors(context).errorColor ?? EcommerceAppColor.red)
                        : (colors(context).primaryColor ??
                            EcommerceAppColor.primary),
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
      ],
    );
  }

  Widget _buildSummaryRow({
    required String title,
    required double value,
    required BuildContext context,
    bool isDiscount = false,
    bool isPayable = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: AppTextStyle(context).bodyText.copyWith(
              fontWeight: isPayable ? FontWeight.bold : FontWeight.w500),
        ),
        Text(
          "${isDiscount ? '-' : ''}${GlobalFunction.price(
            ref: ref,
            price: value.toString(),
          )}",
          style: AppTextStyle(context).bodyText.copyWith(
              fontWeight: isPayable ? FontWeight.bold : FontWeight.w500,
              color: isDiscount ? EcommerceAppColor.primary : null),
        ),
      ],
    );
  }

  Widget _buildBottomNavigationBar({
    required BuildContext context,
    required double adjustedPayableAmount,
    required bool canCheckout,
    required String? statusMessage,
    required bool isErrorMessage,
  }) {
    return ValueListenableBuilder(
        valueListenable: Hive.box(AppConstants.appSettingsBox).listenable(),
        builder: (context, box, _) {
          final appLocal = box.get(AppConstants.appLocal) ?? 'en';
          return Container(
              color: Theme.of(context).scaffoldBackgroundColor,
              padding: EdgeInsets.symmetric(horizontal: 20.w).copyWith(
                  bottom: 14.h,
                  top: 16.h,
                  right: appLocal == 'ar' ? 20.w : null,
                  left: appLocal == 'ar' ? null : 20.w),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Flexible(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              S.of(context).totalAmount,
                              style: AppTextStyle(context).bodyText,
                            ),
                            Gap(4.h),
                            Text(
                              GlobalFunction.price(
                                ref: ref,
                                price: adjustedPayableAmount.toStringAsFixed(2),
                              ),
                              style: AppTextStyle(context).bodyText.copyWith(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16.sp,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Flexible(
                        flex: 3,
                        child: AbsorbPointer(
                          absorbing: !canCheckout,
                          child: CustomButton(
                            buttonText: S.of(context).checkout,
                            onPressed: canCheckout
                                ? () {
                                    context.nav.pushNamed(
                                      Routes.getCheckoutViewRouteName(
                                        AppConstants.appServiceName,
                                      ),
                                      arguments: [
                                        adjustedPayableAmount,
                                        promoCodeController.text.isNotEmpty
                                            ? promoCodeController.text.trim()
                                            : null,
                                        null,
                                      ],
                                    );
                                  }
                                : null,
                            buttonColor: canCheckout
                                ? colors(context).primaryColor
                                : ColorTween(
                                        begin: colors(context).primaryColor,
                                        end: colors(context).light,
                                      ).lerp(0.5),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (statusMessage != null)
                    Padding(
                      padding: EdgeInsets.only(top: 10.h),
                      child: Text(
                        statusMessage,
                        style: AppTextStyle(context).bodyTextSmall.copyWith(
                              color: isErrorMessage
                                  ? (colors(context).errorColor ??
                                      EcommerceAppColor.red)
                                  : (colors(context).primaryColor ??
                                      EcommerceAppColor.primary),
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                ],
              ));
        });
  }

  Widget radioWidget({required bool isActive, void Function()? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 18.h,
        width: 18.w,
        padding: EdgeInsets.all(2.sp),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: EcommerceAppColor.primary,
            width: 2.2,
          ),
        ),
        child: isActive
            ? Container(
                height: 8.h,
                width: 8.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: EcommerceAppColor.primary,
                ),
              )
            : null,
      ),
    );
  }

  Widget get fullWidthPath {
    return DottedBorder(
      customPath: (size) {
        return Path()
          ..moveTo(0, 20)
          ..lineTo(size.width, 20);
      },
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Container(),
      ),
    );
  }

  double _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    if (value is String) {
      return double.tryParse(value) ?? 0.0;
    }
    return 0.0;
  }

  bool checkMultivendor() {
    return ref
        .read(masterControllerProvider.notifier)
        .materModel
        .data
        .isMultiVendor;
  }
}
