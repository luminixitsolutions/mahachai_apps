// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:gap/gap.dart';
import 'package:Maha_chai/components/ecommerce/app_logo.dart';
import 'package:Maha_chai/components/ecommerce/confirmation_dialog.dart';
import 'package:Maha_chai/components/ecommerce/custom_button.dart';
import 'package:Maha_chai/components/ecommerce/custom_cart.dart';
import 'package:Maha_chai/components/ecommerce/custom_transparent_button.dart';
import 'package:Maha_chai/config/app_constants.dart';
import 'package:Maha_chai/config/theme.dart';
import 'package:Maha_chai/controllers/common/master_controller.dart';
import 'package:Maha_chai/controllers/eCommerce/cart/cart_controller.dart';
import 'package:Maha_chai/controllers/eCommerce/product/product_controller.dart';
import 'package:Maha_chai/controllers/eCommerce/shop/shop_controller.dart';
import 'package:Maha_chai/controllers/misc/misc_controller.dart';
import 'package:Maha_chai/generated/l10n.dart';
import 'package:Maha_chai/models/eCommerce/cart/add_to_cart_model.dart';
import 'package:Maha_chai/models/eCommerce/product/product_details.dart';
import 'package:Maha_chai/routes.dart';
import 'package:Maha_chai/services/common/hive_service_provider.dart';
import 'package:Maha_chai/utils/context_less_navigation.dart';
import 'package:Maha_chai/utils/global_function.dart';
import 'package:Maha_chai/views/eCommerce/products/components/product_color_picker.dart';
import 'package:Maha_chai/views/eCommerce/products/components/product_description.dart';
import 'package:Maha_chai/views/eCommerce/products/components/product_details_and_review.dart';
import 'package:Maha_chai/views/eCommerce/products/components/product_image_page_view.dart';
import 'package:Maha_chai/views/eCommerce/products/components/product_size_picker.dart';
import 'package:Maha_chai/views/eCommerce/products/components/shop_info.dart';
import 'package:Maha_chai/views/eCommerce/products/components/similar_products_widget.dart';

class EcommerceProductDetailsLayout extends ConsumerStatefulWidget {
  final int productId;
  const EcommerceProductDetailsLayout({
    super.key,
    required this.productId,
  });

  @override
  ConsumerState<EcommerceProductDetailsLayout> createState() =>
      _EcommerceProductDetailsLayoutState();
}

class _EcommerceProductDetailsLayoutState
    extends ConsumerState<EcommerceProductDetailsLayout> {
  bool isTextExpanded = false;
  bool isFavorite = false;
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    // Hide the navigation bar
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: [SystemUiOverlay.top],
    );
  }

  @override
  void dispose() {
    // Restore the navigation bar when leaving the page
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: [SystemUiOverlay.top, SystemUiOverlay.bottom],
    );
    // Set navigation bar to white with dark icons
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didpop, result) {
        ref.invalidate(selectedSizePriceProvider);
        ref.invalidate(selectedColorPriceProvider);
        // Restore navigation bar when popping
        SystemChrome.setEnabledSystemUIMode(
          SystemUiMode.manual,
          overlays: [SystemUiOverlay.top, SystemUiOverlay.bottom],
        );
        // Set navigation bar to white with dark icons
        SystemChrome.setSystemUIOverlayStyle(
          const SystemUiOverlayStyle(
            systemNavigationBarColor: Colors.white,
            systemNavigationBarIconBrightness: Brightness.dark,
          ),
        );
      },
      child: LoadingWrapperWidget(
        isLoading: ref.watch(cartController).isLoading,
        child: Scaffold(
          appBar: AppBar(
            scrolledUnderElevation: 0,
            leading: IconButton(
              onPressed: () {
                ref.read(shopControllerProvider.notifier).review.clear();
                context.nav.pop();
              },
              icon: Icon(
                Icons.arrow_back,
                color: colors(context).primaryColor,
              ),
            ),
            actions: [
              _buildAppBarRightRow(context: context),
            ],
          ),
          backgroundColor: colors(context).accentColor,
          bottomNavigationBar: ref
              .watch(productDetailsControllerProvider(widget.productId))
              .whenOrNull(
                data: (productDetails) => _buildBottomNavigationBar(
                    context: context, productDetails: productDetails),
              ),
          body: ref
              .watch(productDetailsControllerProvider(widget.productId))
              .when(
                data: (productDetails) => SingleChildScrollView(
                  child: AnimationLimiter(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: AnimationConfiguration.toStaggeredList(
                        duration: const Duration(milliseconds: 500),
                        childAnimationBuilder: (widget) => SlideAnimation(
                            verticalOffset: 50.h,
                            child: FadeInAnimation(
                              child: widget,
                            )),
                        children: [
                          ProductImagePageView(productDetails: productDetails),
                          Gap(8.h),
                          ProductDescription(productDetails: productDetails),
                          Gap(12.h),
                          Visibility(
                            visible: productDetails.product.colors.isNotEmpty,
                            child: ProductColorPicker(
                                productDetails: productDetails),
                          ),
                          Gap(12.h),
                          Visibility(
                            visible: productDetails
                                .product.productSizeList.isNotEmpty,
                            child: ProductSizePicker(
                                productDetails: productDetails),
                          ),
                          Visibility(
                            visible: ref
                                .read(masterControllerProvider.notifier)
                                .materModel
                                .data
                                .isMultiVendor,
                            child: Gap(12.h),
                          ),
                          Visibility(
                              visible: ref
                                  .read(masterControllerProvider.notifier)
                                  .materModel
                                  .data
                                  .isMultiVendor,
                              child: ShopInformation(
                                  productDetails: productDetails)),
                          Gap(12.h),
                          ProductDetailsAndReview(
                            productDetails: productDetails,
                          ),
                          Gap(12.h),
                          SimilarProductsWidget(
                            productDetails: productDetails,
                          ),
                          Gap(12.h),
                        ],
                      ),
                    ),
                  ),
                ),
                error: ((error, stackTrace) => Center(
                      child: Text(
                        error.toString(),
                      ),
                    )),
                loading: () => const Center(
                  child: CircularProgressIndicator(),
                ),
              ),
        ),
      ),
    );
  }

  _buildAppBarRightRow({required BuildContext context}) {
    return SizedBox(
      child: Padding(
        padding: EdgeInsets.only(right: 20.w, bottom: 6.h),
        child: Row(
          children: [
            CustomCartWidget(context: context),
            // Gap(10.w),
            // SvgPicture.asset(
            //   Assets.svg.share,
            //   width: 52.w,
            // )
          ],
        ),
      ),
    );
  }

  _buildBottomNavigationBar(
      {required BuildContext context, required ProductDetails productDetails}) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      height: 70.h,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
        child: Row(
          children: [
            Flexible(
              flex: 1,
              child: AbsorbPointer(
                absorbing: productDetails.product.quantity == 0,
                child: CustomTransparentButton(
                  buttonTextColor: productDetails.product.quantity == 0
                      ? ColorTween(
                          begin: colors(context).primaryColor,
                          end: colors(context).light,
                        ).lerp(0.5)
                      : colors(context).primaryColor,
                  borderColor: productDetails.product.quantity == 0
                      ? ColorTween(
                          begin: colors(context).primaryColor,
                          end: colors(context).light,
                        ).lerp(0.5)
                      : colors(context).primaryColor,
                  buttonText: S.of(context).addToCart,
                  onTap: () => _onTapCart(productDetails, false),
                ),
              ),
            ),
            Gap(10.w),
            Flexible(
              flex: 1,
              child: AbsorbPointer(
                absorbing: productDetails.product.quantity == 0,
                child: CustomButton(
                    buttonText: S.of(context).buyNow,
                    buttonColor: productDetails.product.quantity == 0
                        ? ColorTween(
                            begin: colors(context).primaryColor,
                            end: colors(context).light,
                          ).lerp(0.5)
                        : colors(context).primaryColor,
                    onPressed: () => _onTapCart(productDetails, true)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onTapCart(ProductDetails productDetails, bool isBuyNow) async {
    // Use min_order_quantity if defined, otherwise default to 1
    final int quantityToAdd = productDetails.product.minOrderQuantity ?? 1;
    debugPrint('Product Details - Adding to cart: Product ID: ${productDetails.product.id}, Name: ${productDetails.product.name}, minOrderQuantity: ${productDetails.product.minOrderQuantity}, quantityToAdd: $quantityToAdd');
    final AddToCartModel addToCartModel = AddToCartModel(
      productId: productDetails.product.id,
      quantity: quantityToAdd,
      size: productDetails.product.productSizeList.isNotEmpty
          ? productDetails
              .product.productSizeList[ref.read(selectedProductSizeIndex)].id
          : null,
      color: productDetails.product.colors.isNotEmpty
          ? productDetails
              .product.colors[ref.read(selectedProductColorIndex)!].id
          : null,
    );
    if (!ref.read(hiveServiceProvider).userIsLoggedIn()) {
      _showTheWarningDialog();
    } else {
      // Store min_order_quantity for this product
      if (productDetails.product.minOrderQuantity != null) {
        ref.read(productMinOrderQuantityProvider.notifier).state = {
          ...ref.read(productMinOrderQuantityProvider),
          productDetails.product.id: productDetails.product.minOrderQuantity!,
        };
      }
      
      await ref
          .read(cartController.notifier)
          .addToCart(addToCartModel: addToCartModel);

      if (isBuyNow) {
        context.nav.pushNamed(
            Routes.getMyCartViewRouteName(
              AppConstants.appServiceName,
            ),
            arguments: [false, isBuyNow]);
      }
    }
  }

  _showTheWarningDialog() {
    showDialog(
      barrierColor: colors(GlobalFunction.navigatorKey.currentContext!)
          .accentColor!
          .withOpacity(0.8),
      context: GlobalFunction.navigatorKey.currentContext!,
      builder: (_) => ConfirmationDialog(
        title: S.of(context).youAreNotLoggedIn,
        confirmButtonText:
            S.of(GlobalFunction.navigatorKey.currentContext!).login,
        onPressed: () {
          GlobalFunction.navigatorKey.currentContext!.nav
              .pushNamedAndRemoveUntil(Routes.login, (route) => false);
        },
      ),
    );
  }
}

class LoadingWrapperWidget extends StatelessWidget {
  final Widget child;
  final bool isLoading;
  const LoadingWrapperWidget({
    super.key,
    required this.child,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        if (isLoading)
          const Opacity(
            opacity: 0.3,
            child: ModalBarrier(dismissible: false, color: Colors.black),
          ),
        if (isLoading)
          const Center(
            child: AppLogo(
              withAppName: false,
              isAnimation: true,
            ),
          ),
      ],
    );
  }
}
