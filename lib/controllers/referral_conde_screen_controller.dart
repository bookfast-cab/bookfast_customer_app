import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../handlers/session_handler/session_manager.dart';
import '../models/login_model.dart';
import '../services/networking/api_constants.dart';
import '../services/networking/api_handler.dart';
import '../ui/dialogs/common_alert_dialog.dart';
import '../ui/widgets/app_common_widgets.dart';
import '../utils/app_functions.dart';
import '../utils/app_strings.dart';

class ReferralCodeController extends GetxController {
  var loginModel = LoginModel().obs;
  var referralCodeController = TextEditingController().obs;
  var isLoading = false.obs;

  Future<void> hitReferralCodeApi({
    required Function() callBack,
  }) async {
    final code = referralCodeController.value.text.trim();
    if (code.isEmpty) {
      callBack();
      return;
    }

    if (!await AppFunctions.hasNetwork()) {
      AppCommonWidgets.showAppToast(AppStrings.strNoInternet);
      return;
    }

    isLoading.value = true;
    try {
      Map<String, dynamic> map = {
        "referralCode": code,
      };

      var response = await ApiHandler().post(
        endPoint: ApiConstants.apiCustomerApplyReferralCode,
        data: map,
        addAuthorization: true,
        showLoader: true,
      );

      print("applyReferralCode Response: $response");
      loginModel.value = LoginModel.fromJson(response);

      if (loginModel.value.success == true) {
        AppCommonWidgets.showAppToast("Referral code applied successfully! 🎉");
        if (loginModel.value.data != null) {
          String userJson = json.encode(loginModel.value.data!.toJson());
          await SessionManager.setUserData(userJson);
        }
        callBack();
      } else {
        AppFunctions.openDialog(CommonAlertDialog(
          description: loginModel.value.message ??
              'Invalid or already applied referral code',
          okCallback: () {},
        ));
      }
    } catch (e) {
      debugPrint("Error applying referral code: $e");
      AppCommonWidgets.showAppToast("Failed to apply referral code");
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    referralCodeController.value.dispose();
    super.onClose();
  }
}
