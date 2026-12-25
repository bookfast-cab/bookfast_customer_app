import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../handlers/session_handler/session_manager.dart';
import '../models/login_model.dart';
import '../models/wallet_model.dart';
import '../services/networking/api_constants.dart';
import '../services/networking/api_handler.dart';
import '../ui/widgets/trip_payment_widget.dart';
import '../utils/app_constants.dart';
import '../utils/app_functions.dart';

class WalletScreenController extends GetxController {
  var isLoading = false.obs;
  var isRecharging = false.obs;
  var walletBalance = 0.0.obs;
  var transactions = <WalletTransaction>[].obs;

  final TextEditingController amountController = TextEditingController();
  late Razorpay _razorpay;

  String? _pendingOrderId;
  double _pendingAmount = 0.0;

  @override
  void onInit() {
    super.onInit();
    _initRazorpay();
    fetchWalletData();
  }

  void _initRazorpay() {
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  @override
  void onClose() {
    _razorpay.clear();
    amountController.dispose();
    super.onClose();
  }

  Future<void> fetchWalletData({bool showLoader = true}) async {
    if (showLoader) {
      isLoading.value = true;
    }

    try {
      if (!await AppFunctions.hasNetwork()) {
        isLoading.value = false;
        return;
      }

      var response = await ApiHandler().get(
        endPoint: ApiConstants.apiCustomerGetWalletHistory,
        showLoader: false,
        showErrorMessage: false,
      );

      bool loadedFromHistory = false;
      if (response != null && response is Map<String, dynamic>) {
        WalletModel model = WalletModel.fromJson(response);
        if (model.success == true && model.data != null) {
          walletBalance.value = model.data!.walletBalance;
          transactions.assignAll(model.data!.transactions);
          loadedFromHistory = true;
        }
      }

      if (!loadedFromHistory || walletBalance.value <= 0) {
        var profileResponse = await ApiHandler().get(
          endPoint: ApiConstants.apiCustomerGetProfile,
          showLoader: false,
          showErrorMessage: false,
        );
        if (profileResponse != null && profileResponse is Map) {
          final data = profileResponse["data"];
          if (data is Map) {
            final profileWallet = WalletBalanceHelper.parseAmount(data["wallet"]);
            if (profileWallet != null && (!loadedFromHistory || profileWallet > walletBalance.value)) {
              walletBalance.value = profileWallet < 0 ? 0.0 : profileWallet;
            }
          }
        }
      }

      await WalletBalanceHelper.updateSessionWallet(walletBalance.value);
    } catch (e) {
      debugPrint("Error fetching customer wallet data: $e");
    } finally {
      isLoading.value = false;
    }
  }

  void selectQuickAmount(int amount) {
    amountController.text = amount.toString();
  }

  Future<void> startRechargeFlow(BuildContext context) async {
    String text = amountController.text.trim();
    double? amount = double.tryParse(text);

    if (amount == null || amount <= 0) {
      Get.snackbar(
        "Invalid Amount",
        "Please enter an amount greater than 0",
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
      return;
    }

    if (amount < 1) {
      Get.snackbar(
        "Minimum Amount",
        "Minimum recharge amount is ₹1",
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
      return;
    }

    _pendingAmount = amount;
    isRecharging.value = true;

    try {
      if (!await AppFunctions.hasNetwork()) {
        isRecharging.value = false;
        return;
      }

      // 1. Create Razorpay Order on Backend
      var response = await ApiHandler().post(
        endPoint: ApiConstants.apiCustomerCreateWalletRechargeOrder,
        data: {'amount': amount},
        showLoader: true,
      );

      if (response == null || response is! Map<String, dynamic>) {
        Get.snackbar(
          "Error",
          "Failed to initiate recharge order",
          backgroundColor: Colors.redAccent,
          colorText: Colors.white,
        );
        isRecharging.value = false;
        return;
      }

      bool success = response["success"] == 1 ||
          response["success"] == true ||
          response["status"] == true;

      if (!success || response["data"] == null) {
        Get.snackbar(
          "Error",
          response["message"]?.toString() ?? "Failed to create recharge order",
          backgroundColor: Colors.redAccent,
          colorText: Colors.white,
        );
        isRecharging.value = false;
        return;
      }

      Map<String, dynamic> data = response["data"];
      String orderId = data["orderId"]?.toString() ?? "";
      String razorpayKey = data["key"]?.toString() ?? AppConstants.razorPayKey;
      int amountInPaise = data["amount"] is int
          ? data["amount"]
          : (amount * 100).toInt();

      _pendingOrderId = orderId;

      // 2. Fetch Customer Info from Session
      UserModelData? userModel = await SessionManager.getUserDataModel();
      String contact = userModel?.phoneNumber ?? "";
      String email = userModel?.email ?? "";

      // 3. Open Razorpay Gateway
      var options = {
        'key': razorpayKey,
        'amount': amountInPaise,
        'order_id': orderId,
        'name': 'BookFast',
        'description': 'Customer Wallet Recharge ₹${amount.toStringAsFixed(0)}',
        'prefill': {
          'contact': contact,
          'email': email.isNotEmpty ? email : 'customer@bookfast.in',
        },
        'retry': {'enabled': true, 'max_count': 1},
        'send_sms_hash': true,
        'theme': {'color': '#FF7700'}
      };

      debugPrint("Opening Razorpay for Customer Wallet with options: $options");
      _razorpay.open(options);
    } catch (e) {
      debugPrint("Error starting wallet recharge: $e");
      Get.snackbar(
        "Payment Error",
        "Could not launch payment gateway. Please try again.",
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
    } finally {
      isRecharging.value = false;
    }
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    debugPrint("Razorpay Success: paymentId=${response.paymentId}, orderId=${response.orderId}");

    String orderId = response.orderId ?? _pendingOrderId ?? "";
    String paymentId = response.paymentId ?? "";
    String signature = response.signature ?? "";

    try {
      var verifyResponse = await ApiHandler().post(
        endPoint: ApiConstants.apiCustomerVerifyWalletRecharge,
        data: {
          'orderId': orderId,
          'paymentId': paymentId,
          'signature': signature,
        },
        showLoader: true,
      );

      if (verifyResponse != null &&
          (verifyResponse["success"] == 1 || verifyResponse["success"] == true)) {
        // Refresh wallet
        await fetchWalletData(showLoader: false);

        // Close any bottom sheet or dialog
        if (Get.isDialogOpen == true || Get.isBottomSheetOpen == true) {
          Get.back();
        }

        amountController.clear();

        Get.snackbar(
          "Wallet Recharged!",
          "₹${_pendingAmount.toStringAsFixed(0)} has been successfully added to your wallet.",
          backgroundColor: Colors.green,
          colorText: Colors.white,
          icon: const Icon(Icons.check_circle_outline, color: Colors.white),
          snackPosition: SnackPosition.TOP,
          duration: const Duration(seconds: 4),
          margin: const EdgeInsets.all(16),
        );
      } else {
        Get.snackbar(
          "Verification Failed",
          verifyResponse?["message"]?.toString() ?? "Could not verify payment. If amount was debited, it will reflect shortly.",
          backgroundColor: Colors.orangeAccent,
          colorText: Colors.white,
          duration: const Duration(seconds: 5),
        );
      }
    } catch (e) {
      debugPrint("Error verifying wallet recharge: $e");
      Get.snackbar(
        "Notice",
        "Payment received. Updating your wallet...",
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
      fetchWalletData(showLoader: false);
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    debugPrint("Razorpay Error: code=${response.code}, message=${response.message}");
    Get.snackbar(
      "Payment Cancelled / Failed",
      response.message ?? "The transaction was not completed.",
      backgroundColor: Colors.redAccent,
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
    );
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    debugPrint("External Wallet Selected: ${response.walletName}");
  }
}
