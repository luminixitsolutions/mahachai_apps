// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:Maha_chai/components/ecommerce/decrement_button.dart';
import 'package:Maha_chai/components/ecommerce/increment_button.dart';
import 'package:Maha_chai/config/app_color.dart';
import 'package:Maha_chai/config/app_text_style.dart';
import 'package:Maha_chai/config/theme.dart';

class IncrementDecrementButton extends StatelessWidget {
  final void Function()? increment;
  final void Function()? decrement;
  final int productQuantity;
  final int? minOrderQuantity;
  const IncrementDecrementButton({
    super.key,
    this.increment,
    this.decrement,
    required this.productQuantity,
    this.minOrderQuantity,
  });

  @override
  Widget build(BuildContext context) {
    // Check if decrement should be disabled
    // Disable if minOrderQuantity is set and current quantity is at or below the minimum
    final bool canDecrement = minOrderQuantity == null || 
        productQuantity > minOrderQuantity!;
    
    debugPrint('IncrementDecrementButton - Quantity: $productQuantity, minOrderQuantity: $minOrderQuantity, canDecrement: $canDecrement');
    
    return Row(
      children: [
        DecrementButton(
          buttonColor: colors(context).accentColor,
          iconColor: canDecrement 
              ? EcommerceAppColor.lightGray 
              : EcommerceAppColor.lightGray.withOpacity(0.5),
          onTap: canDecrement ? decrement : null,
        ),
        Gap(10.w),
        Text(
          productQuantity.toString(),
          style: AppTextStyle(context)
              .bodyText
              .copyWith(fontWeight: FontWeight.w600),
        ),
        Gap(10.w),
        IncrementButton(
          buttonColor: colors(context).accentColor,
          iconColor: EcommerceAppColor.lightGray,
          onTap: increment,
        ),
      ],
    );
  }
}
