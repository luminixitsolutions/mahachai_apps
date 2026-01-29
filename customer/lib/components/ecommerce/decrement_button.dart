import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:Maha_chai/config/theme.dart';

class DecrementButton extends StatelessWidget {
  final Color? buttonColor;
  final Color? iconColor;
  final void Function()? onTap;
  const DecrementButton({
    super.key,
    this.buttonColor,
    this.iconColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isEnabled = onTap != null;
    return AbsorbPointer(
      absorbing: !isEnabled,
      child: Material(
        color: buttonColor ?? colors(context).primaryColor?.withOpacity(isEnabled ? 0.1 : 0.05),
        borderRadius: BorderRadius.circular(4.r),
        child: InkWell(
          borderRadius: BorderRadius.circular(8.r),
          onTap: onTap,
          child: Opacity(
            opacity: isEnabled ? 1.0 : 0.5,
            child: Container(
              height: 32.h,
              width: 32.w,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Center(
                child: Icon(
                  Icons.remove,
                  color: iconColor ?? colors(context).primaryColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
