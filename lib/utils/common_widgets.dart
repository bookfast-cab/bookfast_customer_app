import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:bookfast_customer/ui/widgets/app_common_widgets.dart';
import 'package:bookfast_customer/utils/app_colors.dart';
import 'package:bookfast_customer/utils/app_dimens.dart';

class CommonWidgets {
  static void snackBar(String message, {bool isError = true, bool removeAllPrevious = false}) async {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        final context = Get.overlayContext ?? Get.context;
        if (context != null && Overlay.maybeOf(context) != null) {
          Get.snackbar(isError ? "Error" : "Message", message,
              snackPosition: SnackPosition.BOTTOM,
              backgroundColor: isError ? Colors.red : AppColors.dangerPrimaryColor,
              colorText: Colors.white,
              margin: const EdgeInsets.only(bottom: AppDimensions.dmTen, left: AppDimensions.dmTen, right: AppDimensions.dmTen),
              icon: const Icon(Icons.error, color: Colors.white));
        } else {
          AppCommonWidgets.showAppToast(message);
        }
      } catch (e) {
        debugPrint("Error showing snackbar: $e");
        AppCommonWidgets.showAppToast(message);
      }
    });
  }

  static void showSuccessToast(String title, String message) async {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        final context = Get.overlayContext ?? Get.context;
        if (context != null && Overlay.maybeOf(context) != null) {
          Get.snackbar(
            title,
            message,
            snackPosition: SnackPosition.BOTTOM,
            margin: const EdgeInsets.only(bottom: AppDimensions.dmTen, left: AppDimensions.dmTen, right: AppDimensions.dmTen),
            backgroundColor: Colors.green,
            colorText: Colors.white,
            icon: const Icon(Icons.check_circle, color: Colors.white),
          );
        } else {
          AppCommonWidgets.showAppToast(message);
        }
      } catch (e) {
        debugPrint("Error showing success toast: $e");
        AppCommonWidgets.showAppToast(message);
      }
    });
  }
}
