import 'package:cached_network_image/cached_network_image.dart';
import 'package:connectivity_wrapper/connectivity_wrapper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:Maha_chai/components/ecommerce/offline.dart';
import 'package:Maha_chai/config/app_constants.dart';
import 'package:Maha_chai/controllers/common/master_controller.dart';
import 'package:Maha_chai/gen/assets.gen.dart';
import 'package:Maha_chai/routes.dart';
import 'package:Maha_chai/services/common/hive_service_provider.dart';
import 'package:Maha_chai/utils/api_client.dart';
import 'package:Maha_chai/utils/context_less_navigation.dart';
import 'package:Maha_chai/utils/global_function.dart';
import 'package:Maha_chai/views/common/onboarding/onboarding_view.dart';

class SplashLayout extends ConsumerStatefulWidget {
  const SplashLayout({super.key});

  @override
  ConsumerState<SplashLayout> createState() => _SplashLayoutState();
}

class _SplashLayoutState extends ConsumerState<SplashLayout> {
  @override
  void initState() {
    super.initState();

    ConnectivityWrapper.instance.onStatusChange.listen((event) {
      if (event == ConnectivityStatus.CONNECTED) {
        // Navigate to the login screen after a delay
        ref
            .read(masterControllerProvider.notifier)
            .getMasterData()
            .then((response) => {
                  if (response?.data.themeColors.primaryColor != null)
                    {
                      ref.read(hiveServiceProvider).setPrimaryColor(
                          color: response!.data.themeColors.primaryColor),
                    },
                  if (response?.data.appLogo != null)
                    {
                      ref
                          .read(hiveServiceProvider)
                          .setAppLogo(logo: response!.data.appLogo)
                    },
                  if (response?.data.appName != null)
                    {
                      ref
                          .read(hiveServiceProvider)
                          .setAppName(name: response!.data.appName),
                    },
                  if (response?.data.splashLogo != null)
                    {
                      ref
                          .read(hiveServiceProvider)
                          .setSplashLogo(splashLogo: response!.data.splashLogo),
                    }
                });
        Future.wait([
          ref.read(hiveServiceProvider).loadTokenAndUser(),
        ]).then((data) {
          Future.delayed(const Duration(seconds: 3), () {
            if (data.first![0] == true &&
                (data.first![1] == null || data.first![2] == null)) {
              context.nav.pushNamedAndRemoveUntil(
                Routes.getCoreRouteName(AppConstants.appServiceName),
                (route) => false,
              );
            } else if ((data.first![1] != null) && (data.first![2] != null)) {
              ref.read(apiClientProvider).updateToken(token: data.first![1]);
              context.nav.pushNamedAndRemoveUntil(
                Routes.getCoreRouteName(AppConstants.appServiceName),
                (route) => false,
              );
            } else {
              Navigator.pushReplacement(
                context,
                PageRouteBuilder(
                  pageBuilder: ((context, animation, secondaryAnimation) =>
                      const OnboardingView()),
                  transitionDuration: const Duration(milliseconds: 600),
                  barrierColor: Colors.black.withOpacity(0.5),
                  transitionsBuilder:
                      (context, animation, secondaryAnimation, child) {
                    var offsetAnimation = animation.drive(
                        Tween(begin: const Offset(0.0, 1.0), end: Offset.zero));
                    return SlideTransition(
                      position: offsetAnimation,
                      child: child,
                    );
                  },
                ),
              );
            }
          });
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ConnectivityWidgetWrapper(
      offlineWidget: const OfflineScreen(),
      child: Scaffold(
        body: SizedBox(
          width: double.infinity,
          height: double.infinity,
          child: Center(
            child: 
              // Using default logo only - Full screen
              // TODO: Dynamic logo from API - uncomment when needed
              // ValueListenableBuilder(
              //     valueListenable: Hive.box(AppConstants.appSettingsBox)
              //         .listenable(),
              //     builder: (context, settingsBox, _) {
              //       final String? splashLogo = settingsBox.get(
              //         AppConstants.splashLogo,
              //       );
              //       if (splashLogo != null) {
              //         return CachedNetworkImage(
              //           imageUrl: splashLogo,
              //           fit: BoxFit.cover,
              //           width: double.infinity,
              //           height: double.infinity,
              //         );
              //       }
              //       return Assets.png.splashLogo
              //           .image(
              //             fit: BoxFit.cover,
              //             width: double.infinity,
              //             height: double.infinity,
              //           );
              //     })
              Assets.png.splashLogo.image(
                fit: BoxFit.contain,
                width: double.infinity,
                height: double.infinity,
              ),
          ),
        ),
      ),
    );
  }
}

Color hexToColor(String hexString) {
  final buffer = StringBuffer();
  if (hexString.length == 6 || hexString.length == 7) buffer.write('ff');
  buffer.write(hexString.replaceFirst('#', ''));
  return Color(int.parse(buffer.toString(), radix: 16));
}
