import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:Maha_chai/components/ecommerce/add_to_cart_bottom_sheet.dart';
import 'package:Maha_chai/components/ecommerce/increment_button.dart';
import 'package:Maha_chai/config/app_color.dart';
import 'package:Maha_chai/config/app_text_style.dart';
import 'package:Maha_chai/config/theme.dart';
import 'package:Maha_chai/controllers/misc/misc_controller.dart';
import 'package:Maha_chai/utils/global_function.dart';

import '../../../../models/eCommerce/product/product.dart';

class ProductCard extends StatelessWidget {
  final Product product;
  final void Function()? onTap;

  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8.0.r),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(8.0.r),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 5.h),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8.0.r),
            color: Theme.of(context).scaffoldBackgroundColor,
            boxShadow: [
              BoxShadow(
                color: colors(context).accentColor!,
                offset: const Offset(0, 2),
                blurRadius: 10,
                spreadRadius: 0,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildProductImage(context: context),
              _buildProductInformation(context: context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProductImage({required BuildContext context}) {
    return Stack(
      children: [
        SizedBox(
          height: 120.h,
          width: double.infinity,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(5.r),
            child: CachedNetworkImage(
              imageUrl: product.thumbnail,
              fit: BoxFit.contain,
            ),
          ),
        ),
        if (product.discountPercentage != 0)
          _buildDiscountBadge(context: context),
        if (product.quantity == 0) ...[
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(5.r),
                color: Colors.black.withOpacity(0.6),
              ),
              child: Center(
                child: Text(
                  'Out of Stock',
                  style: AppTextStyle(context).subTitle.copyWith(
                        color: colors(context).light,
                      ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDiscountBadge({required BuildContext context}) {
    return Positioned(
      top: 0,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 1.h),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(5.r),
          color: EcommerceAppColor.red,
        ),
        child: Text(
          '-${product.discountPercentage}%',
          style: AppTextStyle(context).bodyTextSmall.copyWith(
                color: colors(context).light,
                fontWeight: FontWeight.w700,
              ),
        ),
      ),
    );
  }

  Widget _buildProductInformation({required BuildContext context}) {
    return Stack(
      children: [
        SizedBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Gap(4.h),
              Text(
                product.name,
                style: AppTextStyle(context)
                    .bodyText
                    .copyWith(fontWeight: FontWeight.w500),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              Gap(4.h),
              _buildReviewAndSoldCount(context: context),
              Gap(4.h),
              _buildPriceAndAddToCart(context: context),
            ],
          ),
        ),
        if (product.quantity == 0 || product.quantity < 0)
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                color: colors(context).accentColor!.withOpacity(0.4),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildReviewAndSoldCount({required BuildContext context}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(
              Icons.star_rounded,
              size: 16.sp,
              color: EcommerceAppColor.carrotOrange,
            ),
            Text(
              product.rating.toString(),
              style: AppTextStyle(context).bodyTextSmall.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            Gap(5.w),
            Text(
              '(${product.totalReviews})',
              style: AppTextStyle(context).bodyTextSmall.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
            )
          ],
        ),
        CircleAvatar(
          radius: 2.5,
          backgroundColor: EcommerceAppColor.lightGray.withOpacity(0.3),
        ),
        Text(
          '${product.totalSold} Sold',
          style: AppTextStyle(context).bodyTextSmall.copyWith(
                fontWeight: FontWeight.w500,
              ),
        ),
      ],
    );
  }

  Widget _buildPriceAndAddToCart({required BuildContext context}) {
    return Consumer(builder: (context, ref, _) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: product.discountPrice > 0
                ? Row(
                    children: [
                      Text(
                        GlobalFunction.price(
                          ref: ref,
                          price: product.discountPrice.toString(),
                        ),
                        style: AppTextStyle(context)
                            .bodyText
                            .copyWith(fontWeight: FontWeight.bold),
                      ),
                      Gap(4.w),
                      Flexible(
                        child: Text(
                          GlobalFunction.price(
                            ref: ref,
                            price: product.price.toString(),
                          ),
                          style: AppTextStyle(context).bodyTextSmall.copyWith(
                                color: EcommerceAppColor.lightGray,
                                decoration: TextDecoration.lineThrough,
                                decorationColor: EcommerceAppColor.lightGray,
                                fontSize: 10.sp,
                              ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  )
                : Text(
                    GlobalFunction.price(
                      ref: ref,
                      price: product.price.toString(),
                    ),
                    style: AppTextStyle(context)
                        .bodyText
                        .copyWith(fontWeight: FontWeight.bold),
                  ),
          ),
          IncrementButton(
            onTap: () {
              ref.refresh(selectedProductSizeIndex.notifier).state;
              ref.refresh(selectedProductColorIndex.notifier).state;
              showModalBottomSheet(
                isScrollControlled: true,
                isDismissible: false,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16.r),
                ),
                context: context,
                builder: (_) => AddToCartBottomSheet(
                  product: product,
                ),
              );
            },
          )
        ],
      );
    });
  }
}
