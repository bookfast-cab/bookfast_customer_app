import 'dart:convert';
import 'dart:math';

import 'package:bookfast_customer/controllers/wallet_screen_controller.dart';
import 'package:bookfast_customer/handlers/session_handler/session_manager.dart';
import 'package:bookfast_customer/models/wallet_model.dart';
import 'package:bookfast_customer/services/networking/api_constants.dart';
import 'package:bookfast_customer/services/networking/api_handler.dart';
import 'package:bookfast_customer/ui/widgets/app_common_widgets.dart';
import 'package:bookfast_customer/utils/app_colors.dart';
import 'package:bookfast_customer/utils/app_functions.dart';
import 'package:bookfast_customer/utils/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class WalletBalanceHelper {
  static double? parseAmount(dynamic raw) {
    if (raw == null) return null;
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw.toString());
  }

  static Future<double?> readSessionWallet() async {
    try {
      String? rawUser = await SessionManager.getUserData();
      if (rawUser != null && rawUser.isNotEmpty) {
        final decoded = json.decode(rawUser);
        if (decoded is Map) {
          final dynamic rawWallet = (decoded["data"] is Map)
              ? decoded["data"]["wallet"]
              : decoded["wallet"];
          final parsed = parseAmount(rawWallet);
          if (parsed != null) return parsed < 0 ? 0.0 : parsed;
        }
      }
    } catch (_) {}
    return null;
  }

  static Future<void> updateSessionWallet(double newBalance) async {
    try {
      String? rawUser = await SessionManager.getUserData();
      if (rawUser != null && rawUser.isNotEmpty) {
        Map<String, dynamic> userMap = json.decode(rawUser);
        if (userMap["data"] != null && userMap["data"] is Map) {
          userMap["data"]["wallet"] = newBalance;
        } else {
          userMap["wallet"] = newBalance;
        }
        await SessionManager.setUserData(json.encode(userMap));
      }
    } catch (_) {}
  }

  /// Fetches the live wallet balance from `getWalletHistory` (if available)
  /// and falls back to `profile` (`api/customers/profile`) when needed.
  static Future<double> fetchLiveWalletBalance() async {
    double? balance = await readSessionWallet();

    if (!await AppFunctions.hasNetwork()) {
      return balance ?? 0.0;
    }

    bool gotFromWalletApi = false;
    try {
      var walletResponse = await ApiHandler().get(
        endPoint: ApiConstants.apiCustomerGetWalletHistory,
        showLoader: false,
        showErrorMessage: false,
        addAuthorization: true,
      );
      if (walletResponse != null && walletResponse is Map<String, dynamic>) {
        WalletModel model = WalletModel.fromJson(walletResponse);
        if (model.success == true && model.data != null) {
          balance = model.data!.walletBalance < 0 ? 0.0 : model.data!.walletBalance;
          gotFromWalletApi = true;
        }
      }
    } catch (_) {}

    if (!gotFromWalletApi || (balance ?? 0.0) <= 0.0) {
      try {
        var profileResponse = await ApiHandler().get(
          endPoint: ApiConstants.apiCustomerGetProfile,
          showLoader: false,
          showErrorMessage: false,
          addAuthorization: true,
        );
        if (profileResponse != null && profileResponse is Map) {
          final data = profileResponse["data"];
          if (data is Map) {
            final profileWallet = parseAmount(data["wallet"]);
            if (profileWallet != null) {
              if (!gotFromWalletApi || profileWallet > (balance ?? 0.0)) {
                balance = profileWallet < 0 ? 0.0 : profileWallet;
              }
            }
          }
        }
      } catch (_) {}
    }

    final finalBalance = balance ?? 0.0;
    await updateSessionWallet(finalBalance);
    return finalBalance;
  }
}

class TripPaymentCard extends StatefulWidget {
  final int tripId;
  final String tripLabel;
  final double totalFare;
  final bool initialPaymentSettled;
  final String? initialSettledMode;
  final double initialWalletPaid;
  final double initialCashPaid;
  final bool showCardDecoration;
  final void Function({
    required String mode,
    required double walletPaid,
    required double remainingCash,
    required double updatedWallet,
  })? onPaymentSuccess;

  const TripPaymentCard({
    super.key,
    required this.tripId,
    required this.tripLabel,
    required this.totalFare,
    this.initialPaymentSettled = false,
    this.initialSettledMode,
    this.initialWalletPaid = 0.0,
    this.initialCashPaid = 0.0,
    this.showCardDecoration = true,
    this.onPaymentSuccess,
  });

  @override
  State<TripPaymentCard> createState() => _TripPaymentCardState();
}

class _TripPaymentCardState extends State<TripPaymentCard> {
  double _walletBalance = 0.0;
  bool _isWalletLoading = true;
  String _selectedPaymentMode = 'cash';
  bool _isSubmittingPayment = false;
  late bool _isPaymentSettled;
  String? _settledMode;
  double _settledWalletPaid = 0.0;
  double _settledCashPaid = 0.0;

  @override
  void initState() {
    super.initState();
    _isPaymentSettled = widget.initialPaymentSettled;
    _settledMode = widget.initialSettledMode;
    _settledWalletPaid = widget.initialWalletPaid;
    _settledCashPaid = widget.initialCashPaid;
    _loadWalletBalance();
  }

  @override
  void didUpdateWidget(covariant TripPaymentCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialPaymentSettled && !_isPaymentSettled) {
      _isPaymentSettled = true;
      _settledMode = widget.initialSettledMode;
      _settledWalletPaid = widget.initialWalletPaid;
      _settledCashPaid = widget.initialCashPaid;
    }
  }

  Future<void> _loadWalletBalance() async {
    final cached = await WalletBalanceHelper.readSessionWallet();
    if (cached != null && mounted) {
      setState(() {
        _walletBalance = cached;
        if (_walletBalance > 0 && !_isPaymentSettled) {
          _selectedPaymentMode = 'wallet';
        }
      });
    }

    final liveBalance = await WalletBalanceHelper.fetchLiveWalletBalance();
    if (mounted) {
      setState(() {
        _walletBalance = liveBalance;
        _isWalletLoading = false;
        if (!_isPaymentSettled) {
          _selectedPaymentMode = _walletBalance > 0 ? 'wallet' : 'cash';
        }
      });
    }
  }

  String _settledBadgeLabel() {
    if (_settledMode == 'wallet') return "Paid via Wallet";
    if (_settledMode == 'wallet_and_cash') return "Wallet + Cash";
    if (_settledMode == 'cash') return "Direct Cash";
    return "Confirmed";
  }

  Future<void> _submitTripPayment() async {
    if (_selectedPaymentMode == 'wallet' && _walletBalance <= 0) {
      AppCommonWidgets.showAppToast("Insufficient wallet balance. Please select Direct Cash.");
      return;
    }

    if (!await AppFunctions.hasNetwork()) {
      AppCommonWidgets.showAppToast(AppStrings.strNoInternet);
      return;
    }

    setState(() => _isSubmittingPayment = true);
    try {
      var response = await ApiHandler().post(
        endPoint: ApiConstants.apiCustomerPayTrip,
        data: {
          "tripId": widget.tripId,
          "paymentMode": _selectedPaymentMode,
        },
        showLoader: false,
        addAuthorization: true,
      );

      if (response != null && (response["success"] == 1 || response["success"] == true)) {
        final data = response["data"] is Map
            ? Map<String, dynamic>.from(response["data"])
            : <String, dynamic>{};
        final double walletPaid =
            double.tryParse(data["walletPaid"]?.toString() ?? '0') ?? 0.0;
        final double remainingCash =
            double.tryParse(data["remainingCash"]?.toString() ?? '0') ?? 0.0;
        final double updatedWallet =
            double.tryParse(data["customerWalletBalance"]?.toString() ?? '') ?? _walletBalance;
        final String mode = data["paymentMode"]?.toString() ?? _selectedPaymentMode;

        await WalletBalanceHelper.updateSessionWallet(updatedWallet);
        if (Get.isRegistered<WalletScreenController>()) {
          Get.find<WalletScreenController>().fetchWalletData(showLoader: false);
        }

        if (mounted) {
          setState(() {
            _walletBalance = updatedWallet;
            _isPaymentSettled = true;
            _settledMode = mode;
            _settledWalletPaid = walletPaid;
            _settledCashPaid = remainingCash;
          });
        }

        AppCommonWidgets.showAppToast(
          response["message"]?.toString() ?? "Payment confirmed successfully",
        );

        widget.onPaymentSuccess?.call(
          mode: mode,
          walletPaid: walletPaid,
          remainingCash: remainingCash,
          updatedWallet: updatedWallet,
        );
      } else {
        AppCommonWidgets.showAppToast(
          response?["message"]?.toString() ?? "Failed to confirm payment",
        );
      }
    } catch (e) {
      AppCommonWidgets.showAppToast("Error processing payment: $e");
    } finally {
      if (mounted) {
        setState(() => _isSubmittingPayment = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final double totalFare = widget.totalFare < 0 ? 0.0 : widget.totalFare;
    final double walletUsable = min(_walletBalance, totalFare);
    final double remainingCash = max(0.0, totalFare - walletUsable);
    final bool hasWalletBalance = _walletBalance > 0;
    final bool isFullWallet = _walletBalance >= totalFare && totalFare > 0;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Payment Option",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(20),
              ),
              child: _isWalletLoading
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      "Wallet: ₹${_walletBalance.toStringAsFixed(2)}",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade800,
                      ),
                    ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_isPaymentSettled) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.green.shade700, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      "Payment Confirmed (${_settledBadgeLabel()})",
                      style: TextStyle(
                        color: Colors.green.shade800,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                if (_settledWalletPaid > 0 || _settledCashPaid > 0) ...[
                  const SizedBox(height: 10),
                  if (_settledWalletPaid > 0)
                    _buildBreakdownRow(
                      "Paid from Wallet (Credited to Driver)",
                      "₹${_settledWalletPaid.toStringAsFixed(2)}",
                      Colors.green.shade800,
                    ),
                  if (_settledCashPaid > 0) ...[
                    const SizedBox(height: 4),
                    _buildBreakdownRow(
                      "Pay Cash to Driver",
                      "₹${_settledCashPaid.toStringAsFixed(2)}",
                      Colors.orange.shade900,
                    ),
                  ],
                ],
              ],
            ),
          ),
        ] else ...[
          _buildOptionTile(
            mode: 'wallet',
            enabled: hasWalletBalance,
            icon: Icons.account_balance_wallet_rounded,
            iconColor: AppColors.bfprimarythemeColor2,
            title: !hasWalletBalance
                ? "Pay with Wallet"
                : (isFullWallet ? "Pay Full via Wallet" : "Wallet + Remaining Cash"),
            subtitle: !hasWalletBalance
                ? "Insufficient wallet balance (₹0.00)"
                : (isFullWallet
                    ? "₹${walletUsable.toStringAsFixed(2)} will be added to driver's wallet"
                    : "Wallet: ₹${walletUsable.toStringAsFixed(2)}  •  Cash: ₹${remainingCash.toStringAsFixed(2)}"),
          ),
          const SizedBox(height: 10),
          _buildOptionTile(
            mode: 'cash',
            enabled: true,
            icon: Icons.payments_rounded,
            iconColor: Colors.green.shade700,
            title: "Pay Direct Cash",
            subtitle: "Pay full ₹${totalFare.toStringAsFixed(2)} in cash directly to driver",
          ),
          if (_selectedPaymentMode == 'wallet' && hasWalletBalance) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F8FC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  _buildBreakdownRow(
                    "Total Ride Fare",
                    "₹${totalFare.toStringAsFixed(2)}",
                    Colors.black87,
                  ),
                  const SizedBox(height: 4),
                  _buildBreakdownRow(
                    "From Wallet (to Driver Wallet)",
                    "-₹${walletUsable.toStringAsFixed(2)}",
                    AppColors.bfprimarythemeColor2,
                  ),
                  const Divider(height: 14),
                  _buildBreakdownRow(
                    "Remaining Cash to Pay",
                    "₹${remainingCash.toStringAsFixed(2)}",
                    remainingCash > 0 ? Colors.orange.shade900 : Colors.green.shade700,
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.bfprimarythemeColor2,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _isSubmittingPayment ? null : _submitTripPayment,
              child: _isSubmittingPayment
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text(
                      _selectedPaymentMode == 'wallet' && hasWalletBalance
                          ? (remainingCash > 0
                              ? "Pay ₹${walletUsable.toStringAsFixed(0)} Wallet + ₹${remainingCash.toStringAsFixed(0)} Cash"
                              : "Pay ₹${walletUsable.toStringAsFixed(0)} via Wallet")
                          : "Confirm Direct Cash (₹${totalFare.toStringAsFixed(0)})",
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
            ),
          ),
        ],
      ],
    );

    if (!widget.showCardDecoration) return content;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: content,
    );
  }

  Widget _buildOptionTile({
    required String mode,
    required bool enabled,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
  }) {
    final bool isSelected = _selectedPaymentMode == mode && enabled;
    return InkWell(
      onTap: enabled
          ? () {
              setState(() => _selectedPaymentMode = mode);
            }
          : null,
      borderRadius: BorderRadius.circular(12),
      child: Opacity(
        opacity: enabled ? 1.0 : 0.55,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.bfprimarythemeColor2.withValues(alpha: 0.06)
                : Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? AppColors.bfprimarythemeColor2 : Colors.grey.shade300,
              width: isSelected ? 1.6 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: isSelected ? AppColors.bfprimarythemeColor2 : Colors.grey.shade400,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBreakdownRow(String label, String value, Color valueColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            color: valueColor,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

void showTripPaymentBottomSheet({
  required BuildContext context,
  required int tripId,
  required String tripLabel,
  required double totalFare,
  required VoidCallback onPaid,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) {
      return Container(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 16,
          bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Ride #$tripLabel Payment",
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.black54),
                      onPressed: () => Navigator.of(sheetCtx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                TripPaymentCard(
                  tripId: tripId,
                  tripLabel: tripLabel,
                  totalFare: totalFare,
                  showCardDecoration: false,
                  onPaymentSuccess: ({
                    required mode,
                    required walletPaid,
                    required remainingCash,
                    required updatedWallet,
                  }) {
                    if (Navigator.of(sheetCtx).canPop()) {
                      Navigator.of(sheetCtx).pop();
                    }
                    onPaid();
                  },
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

