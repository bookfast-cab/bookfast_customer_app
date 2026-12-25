import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../handlers/session_handler/session_manager.dart';
import '../models/get_profile_model.dart';
import '../models/login_model.dart';
import '../models/referral_details_model.dart';
import '../services/networking/api_constants.dart';
import '../services/networking/api_handler.dart';
import '../ui/widgets/app_common_widgets.dart';
import '../utils/app_functions.dart';

class ReferAndFriendScreenController extends GetxController {
  var isLoading = false.obs;
  var isHistoryLoading = false.obs;

  var referralCode = ''.obs;

  // "Refer Friend" Content strictly from API (No hardcoded fallbacks)
  var title = ''.obs;
  var description = ''.obs;
  var shareUrl = ''.obs;
  var shareUrlAndroid = ''.obs;
  var shareUrlIos = ''.obs;
  var shareMessage = ''.obs;
  var rewardAmount = ''.obs;
  var bannerImage = ''.obs;

  // "How It Works" Content strictly from API (No hardcoded fallbacks)
  var howItWorks = <String>[].obs;
  var howItWorksRaw = ''.obs;

  // "My Referrals" List & Status strictly from API
  var referredUsers = <ReferredUser>[].obs;
  var totalReferrals = 0.obs;
  var totalEarned = ''.obs;

  @override
  void onInit() {
    super.onInit();
    fetchReferralDetails();
  }

  Future<void> fetchReferralDetails({bool showLoader = true}) async {
    if (showLoader) {
      isLoading.value = true;
    }

    try {
      // 1. Load user referral code from Session
      await _loadLocalUserData();

      // 2. Fetch fresh profile from API
      await _fetchUserProfile();

      // 3. Fetch dynamic referral & how-it-works details from API
      await _fetchReferralApiDetails();

      // 4. Fetch referral history / referred users from API
      await _fetchReferralHistoryApi();
    } catch (e) {
      debugPrint("Error fetching referral details: $e");
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _loadLocalUserData() async {
    try {
      UserModelData? user = await SessionManager.getUserDataModel();
      if (user?.referralCode != null && user!.referralCode!.isNotEmpty) {
        referralCode.value = user.referralCode!;
      }
    } catch (e) {
      debugPrint("Error loading local user data: $e");
    }
  }

  Future<void> _fetchUserProfile() async {
    try {
      if (!await AppFunctions.hasNetwork()) return;

      var response = await ApiHandler().get(
        endPoint: ApiConstants.apiCustomerGetProfile,
        showLoader: false,
      );

      if (response != null && response is Map<String, dynamic>) {
        ProfileModel model = ProfileModel.fromJson(response);
        if (model.success == true && model.data != null) {
          if (model.data?.referralCode != null &&
              model.data!.referralCode!.isNotEmpty) {
            referralCode.value = model.data!.referralCode!;
          }
        }
      }
    } catch (e) {
      debugPrint("Error fetching profile in referral: $e");
    }
  }

  Future<void> _fetchReferralApiDetails() async {
    try {
      if (!await AppFunctions.hasNetwork()) return;

      var response = await ApiHandler().get(
        endPoint: ApiConstants.apiCustomerGetReferralDetails,
        showLoader: false,
      );

      if (response != null && response is Map<String, dynamic>) {
        ReferralDetailsModel model = ReferralDetailsModel.fromJson(response);
        if (model.data != null) {
          final data = model.data!;

          // 1. Refer Friend Content from API
          if (data.title != null && data.title!.trim().isNotEmpty) {
            title.value = data.title!.trim();
          }
          if (data.description != null && data.description!.trim().isNotEmpty) {
            description.value = data.description!.trim();
          }
          if (data.shareUrl != null && data.shareUrl!.trim().isNotEmpty) {
            shareUrl.value = data.shareUrl!.trim();
          }
          if (data.shareUrlAndroid != null &&
              data.shareUrlAndroid!.trim().isNotEmpty) {
            shareUrlAndroid.value = data.shareUrlAndroid!.trim();
          }

          if (data.shareUrlIos != null &&
              data.shareUrlIos!.trim().isNotEmpty) {
            shareUrlIos.value = data.shareUrlIos!.trim();
          }
          if (data.shareMessage != null && data.shareMessage!.trim().isNotEmpty) {
            shareMessage.value = data.shareMessage!.trim();
          }
          if (data.rewardAmount != null &&
              data.rewardAmount.toString().trim().isNotEmpty) {
            rewardAmount.value = data.rewardAmount.toString().trim();
          }
          if (data.bannerImage != null && data.bannerImage!.trim().isNotEmpty) {
            bannerImage.value = data.bannerImage!.trim();
          }
          if (data.referralCode != null &&
              data.referralCode!.trim().isNotEmpty) {
            referralCode.value = data.referralCode!.trim();
          }

          // 2. How It Works Content from API
          if (data.howItWorks != null && data.howItWorks!.isNotEmpty) {
            howItWorks.value = data.howItWorks!;
          }
          if (data.howItWorksRaw != null && data.howItWorksRaw!.trim().isNotEmpty) {
            howItWorksRaw.value = data.howItWorksRaw!.trim();
          }

          // 3. Referred Users List from getReferralDetails (if present)
          if (data.referrals != null && data.referrals!.isNotEmpty) {
            referredUsers.value = data.referrals!;
            totalReferrals.value = data.totalReferrals ?? data.referrals!.length;
            if (data.totalEarned != null) {
              totalEarned.value = data.totalEarned.toString();
            }
          }
        }
      }
    } catch (e) {
      debugPrint("Referral API endpoint not reachable or pending: $e");
    }
  }

  Future<void> _fetchReferralHistoryApi() async {
    try {
      if (!await AppFunctions.hasNetwork()) return;

      var response = await ApiHandler().get(
        endPoint: ApiConstants.apiCustomerGetReferralHistory,
        showLoader: false,
      );

      if (response != null && response is Map<String, dynamic>) {
        dynamic rawList = response["data"] ??
            response["referrals"] ??
            response["history"] ??
            response["result"] ??
            response["users"];

        if (rawList is List && rawList.isNotEmpty) {
          final list = rawList
              .map((x) => ReferredUser.fromJson(
                  x is Map<String, dynamic> ? x : Map<String, dynamic>.from(x)))
              .toList();

          if (list.isNotEmpty) {
            referredUsers.value = list;
            totalReferrals.value = list.length;
          }
        }

        if (response["total_earned"] != null) {
          totalEarned.value = response["total_earned"].toString();
        } else if (response["totalEarned"] != null) {
          totalEarned.value = response["totalEarned"].toString();
        }
      }
    } catch (e) {
      debugPrint("Referral history API error or endpoint pending: $e");
    }
  }

  String getActiveShareUrl() {
    try {
      if (Platform.isAndroid && shareUrlAndroid.value.trim().isNotEmpty) {
        return shareUrlAndroid.value.trim();
      } else if (Platform.isIOS && shareUrlIos.value.trim().isNotEmpty) {
        return shareUrlIos.value.trim();
      }

      return '';
    } catch (e) {
      debugPrint("Error checking platform in getActiveShareUrl: $e");
    }
    return "";
  }

  String getFormattedShareMessage() {
    String code = referralCode.value.trim();
    String activeUrl = getActiveShareUrl();

    String msg = shareMessage.value.trim();

    if (msg.isNotEmpty) {
      if (code.isNotEmpty) {
        if (msg.contains('{code}')) {
          msg = msg.replaceAll('{code}', code);
        } else if (!msg.contains(code)) {
          msg = "$msg\nReferral Code: $code";
        }
      }

      if (activeUrl.isNotEmpty) {
        if (msg.contains('{url}')) {
          msg = msg.replaceAll('{url}', activeUrl);
        } else if (!msg.contains(activeUrl)) {
          msg = "$msg\n$activeUrl";
        }
      }

      return msg;
    }

    if (activeUrl.isNotEmpty && code.isNotEmpty) {
      return "Use my referral code $code\n$activeUrl";
    } else if (activeUrl.isNotEmpty) {
      return activeUrl;
    } else if (code.isNotEmpty) {
      return "Referral Code: $code";
    }
    return "";
  }

  void shareReferral({BuildContext? context}) {
    try {
      final message = getFormattedShareMessage();
      if (message.isEmpty) {
        AppCommonWidgets.showAppToast("No share link or code available");
        return;
      }
      debugPrint("shareReferral -> message: $message");
      AppFunctions.shareMyApp(message, context: context);
    } catch (e) {
      debugPrint("Error in shareReferral: $e");
      final message = getFormattedShareMessage();
      if (message.isNotEmpty) {
        Clipboard.setData(ClipboardData(text: message));
        AppCommonWidgets.showAppToast("Referral link copied to clipboard!");
      }
    }
  }

  void copyReferralCode() {
    if (referralCode.value.isEmpty) {
      AppCommonWidgets.showAppToast("No referral code available");
      return;
    }
    Clipboard.setData(ClipboardData(text: referralCode.value));
    AppCommonWidgets.showAppToast("Referral code copied to clipboard!");
  }

  void copyShareUrl() {
    final targetUrl = getActiveShareUrl();
    if (targetUrl.isEmpty) {
      AppCommonWidgets.showAppToast("No link available");
      return;
    }
    Clipboard.setData(ClipboardData(text: targetUrl));
    AppCommonWidgets.showAppToast("Share link copied to clipboard!");
  }

  // Backward compatibility
  void shareReferCode(String referCode) {
    if (referCode.isNotEmpty && referralCode.value.isEmpty) {
      referralCode.value = referCode;
    }
    shareReferral();
  }
}
