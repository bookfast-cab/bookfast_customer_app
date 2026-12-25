import 'package:bookfast_customer/models/trip_detail_model.dart';
import 'package:bookfast_customer/services/networking/api_constants.dart';
import 'package:bookfast_customer/services/networking/api_handler.dart';
import 'package:bookfast_customer/ui/screens/home_map_view_screen.dart';
import 'package:bookfast_customer/ui/widgets/app_common_widgets.dart';
import 'package:bookfast_customer/ui/widgets/trip_payment_widget.dart';
import 'package:bookfast_customer/utils/app_colors.dart';
import 'package:bookfast_customer/utils/app_functions.dart';
import 'package:bookfast_customer/utils/app_network_image.dart';
import 'package:bookfast_customer/utils/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';

class TripCompletedScreen extends StatefulWidget {
  final TripDetailData? tripDetail;
  final String tripId;

  const TripCompletedScreen({
    super.key,
    this.tripDetail,
    required this.tripId,
  });

  @override
  State<TripCompletedScreen> createState() => _TripCompletedScreenState();
}

class _TripCompletedScreenState extends State<TripCompletedScreen> {
  TripDetailData? _tripDetail;
  bool _isLoading = false;

  double _selectedRating = 5.0;
  final TextEditingController _feedbackController = TextEditingController();
  bool _isSubmittingRating = false;
  bool _hasRated = false;

  bool _isPaymentSettled = false;
  String? _settledMode;
  double _settledWalletPaid = 0.0;
  double _settledCashPaid = 0.0;

  @override
  void initState() {
    super.initState();
    _tripDetail = widget.tripDetail;
    _syncSettledPaymentFromTrip(_tripDetail);
    if (_tripDetail == null || _tripDetail?.pickupAddress == null) {
      _fetchTripDetail();
    }
  }

  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }

  Future<void> _fetchTripDetail() async {
    if (widget.tripId.isEmpty) return;
    setState(() => _isLoading = true);
    try {
      var response = await ApiHandler().get(
        endPoint: ApiConstants.apiCustomerGetTripDetail(widget.tripId),
        addAuthorization: true,
        showLoader: false,
      );
      TripDetailModel model = TripDetailModel.fromJson(response);
      if ((model.success ?? 0) == 1 && model.data != null) {
        setState(() {
          _tripDetail = model.data;
          _syncSettledPaymentFromTrip(model.data);
        });
      }
    } catch (e) {
      debugPrint("Error fetching trip detail on completed screen: $e");
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _syncSettledPaymentFromTrip(TripDetailData? detail) {
    if (detail == null) return;
    final pd = detail.paymentDetail;
    if (pd?.paymentSettled == true) {
      _isPaymentSettled = true;
      _settledMode = pd?.customerPaymentMode;
      _settledWalletPaid = pd?.walletPaid ?? 0.0;
      _settledCashPaid = pd?.cashPaid ?? 0.0;
    } else if (detail.paymentMethod == 1 ||
        detail.paymentMethod == '1' ||
        detail.paymentMethod == 2 ||
        detail.paymentMethod == '2') {
      _isPaymentSettled = true;
      _settledMode = (detail.paymentMethod == 2 || detail.paymentMethod == '2')
          ? 'wallet_and_cash'
          : 'wallet';
    }
  }

  double get _totalFareAmount {
    final parsed = double.tryParse(_tripDetail?.total?.toString() ?? '0') ?? 0.0;
    return parsed < 0 ? 0.0 : parsed;
  }

  Future<void> _submitRating() async {
    final tripIdInt = int.tryParse(widget.tripId) ?? _tripDetail?.id;
    if (tripIdInt == null) {
      AppCommonWidgets.showAppToast("Invalid trip ID");
      return;
    }

    if (!await AppFunctions.hasNetwork()) {
      AppCommonWidgets.showAppToast(AppStrings.strNoInternet);
      return;
    }

    setState(() => _isSubmittingRating = true);

    try {
      Map<String, dynamic> body = {
        "tripId": tripIdInt,
        "rating": _selectedRating,
        "driver_rating": _selectedRating,
        "customer_rating": _selectedRating,
        "feedback": _feedbackController.text.trim(),
        "driver_feedback": _feedbackController.text.trim(),
        "customer_feedback": _feedbackController.text.trim(),
      };

      var response = await ApiHandler().post(
        endPoint: ApiConstants.apiCustomerRateTrip,
        data: body,
        showLoader: false,
        addAuthorization: true,
      );

      if (response != null && (response["success"] == 1 || response["success"] == true)) {
        AppCommonWidgets.showAppToast(response["message"] ?? "Rating submitted successfully");
        setState(() {
          _hasRated = true;
        });
      } else {
        AppCommonWidgets.showAppToast(response?["message"] ?? "Failed to submit rating");
      }
    } catch (e) {
      AppCommonWidgets.showAppToast("Error submitting rating: $e");
    } finally {
      if (mounted) {
        setState(() => _isSubmittingRating = false);
      }
    }
  }

  void _navigateToHome() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const HomeMapViewScreen()),
      (route) => false,
    );
  }

  String _getSentimentText(double rating) {
    if (rating >= 5.0) return "Excellent! 🌟";
    if (rating >= 4.0) return "Very Good! 😊";
    if (rating >= 3.0) return "Good 🙂";
    if (rating >= 2.0) return "Average 😐";
    return "Poor 😞";
  }

  String _getVehicleTypeName(int? type) {
    switch (type) {
      case 6:
        return 'Bike';
      case 5:
        return 'Auto';
      default:
        return 'Car';
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        _navigateToHome();
        return false;
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF6F8FC),
        appBar: AppBar(
          backgroundColor: AppColors.bfprimarythemeColor2,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.close_rounded, color: Colors.white, size: 26),
            onPressed: _navigateToHome,
          ),
          title: const Text(
            "Trip Summary",
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          centerTitle: true,
          actions: [
            TextButton(
              onPressed: _navigateToHome,
              child: const Text(
                "Done",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                child: Column(
                  children: [
                    // ── 1. Top Success Badge & Fare Card ──
                    _buildSuccessHeader(),

                    const SizedBox(height: 16),

                    // ── 2. Fare & Trip Info ──
                    _buildFareSummaryCard(),

                    const SizedBox(height: 16),

                    // ── 2.5 Payment Method Selection (Wallet + Remaining Cash / Direct Cash) ──
                    _buildPaymentSelectionCard(),

                    const SizedBox(height: 16),

                    // ── 3. Driver & Vehicle Info ──
                    _buildDriverCard(),

                    const SizedBox(height: 16),

                    // ── 4. Route Card ──
                    _buildRouteCard(),

                    const SizedBox(height: 16),

                    // ── 5. Feedback & Rating Section ──
                    _buildRatingCard(),

                    const SizedBox(height: 24),

                    // ── 6. Bottom Close Button ──
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.bfprimarythemeColor2,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: _navigateToHome,
                        child: const Text(
                          "Back to Home",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildSuccessHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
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
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check_circle_rounded,
              color: Colors.green.shade600,
              size: 46,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            "Ride Completed!",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "Thank you for riding with BookFast.",
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }

  String _getPaymentBadgeLabel() {
    final mode = _settledMode ?? _tripDetail?.paymentDetail?.customerPaymentMode;
    if (mode == 'wallet') return "Paid via Wallet";
    if (mode == 'wallet_and_cash') return "Wallet + Cash";
    if (mode == 'cash') return "Direct Cash";

    final pm = _tripDetail?.paymentMethod;
    if (pm == 2 || pm == '2') return "Wallet + Cash";
    if (pm == 1 || pm == '1') return "Online / Wallet";
    if (pm == 0 || pm == '0') return "Cash on Drop";
    return "Select Payment";
  }

  Widget _buildFareSummaryCard() {
    final totalFare = _tripDetail?.total ?? '0';
    final distance = _tripDetail?.distance ?? '';
    final paymentMethod = _getPaymentBadgeLabel();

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Total Fare",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade700,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.bfprimarythemeColor2.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  paymentMethod,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.bfprimarythemeColor2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            "₹$totalFare",
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w900,
              color: Colors.black87,
            ),
          ),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildTripStatItem(
                icon: Icons.confirmation_number_outlined,
                label: "Trip ID",
                value: "#${widget.tripId.isNotEmpty ? widget.tripId : (_tripDetail?.id ?? '')}",
              ),
              if (distance.isNotEmpty)
                _buildTripStatItem(
                  icon: Icons.route_outlined,
                  label: "Distance",
                  value: "$distance km",
                ),
              _buildTripStatItem(
                icon: Icons.directions_car_outlined,
                label: "Vehicle",
                value: _getVehicleTypeName(_tripDetail?.vehicleType),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentSelectionCard() {
    final int? tripIdInt = int.tryParse(widget.tripId) ?? _tripDetail?.id;
    if (tripIdInt == null) return const SizedBox.shrink();

    return TripPaymentCard(
      tripId: tripIdInt,
      tripLabel: widget.tripId.isNotEmpty ? widget.tripId : tripIdInt.toString(),
      totalFare: _totalFareAmount,
      initialPaymentSettled: _isPaymentSettled,
      initialSettledMode: _settledMode,
      initialWalletPaid: _settledWalletPaid,
      initialCashPaid: _settledCashPaid,
      onPaymentSuccess: ({
        required mode,
        required walletPaid,
        required remainingCash,
        required updatedWallet,
      }) {
        if (!mounted) return;
        setState(() {
          _isPaymentSettled = true;
          _settledMode = mode;
          _settledWalletPaid = walletPaid;
          _settledCashPaid = remainingCash;
          _tripDetail?.paymentMethod = mode == 'wallet' ? 1 : (mode == 'wallet_and_cash' ? 2 : 0);
        });
      },
    );
  }

  Widget _buildTripStatItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey.shade500),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDriverCard() {
    final driver = _tripDetail?.driver;
    final driverName = driver?.driverName ?? "Your Driver";
    final vehicleRc = driver?.vehicleRcNo ?? "N/A";
    final profileImage = driver?.driverProfile ?? "";

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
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
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.grey.shade200, width: 2),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(100),
              child: profileImage.isNotEmpty
                  ? AppNetworkImage(
                      imageUrl: AppFunctions.getImagePath(profileImage),
                      height: 54,
                      width: 54,
                      radius: 100,
                    )
                  : CircleAvatar(
                      radius: 27,
                      backgroundColor: Colors.grey.shade200,
                      child: Icon(Icons.person, size: 30, color: Colors.grey.shade600),
                    ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  driverName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Text(
                        vehicleRc,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _getVehicleTypeName(_tripDetail?.vehicleType),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRouteCard() {
    final pickup = _tripDetail?.pickupAddress ?? "Pickup Address";
    final drop = _tripDetail?.dropAddress ?? "Drop Address";

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Route Details",
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  const Icon(Icons.circle, color: Colors.green, size: 14),
                  Container(
                    width: 2,
                    height: 32,
                    color: Colors.grey.shade300,
                  ),
                  const Icon(Icons.circle, color: Colors.red, size: 14),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pickup,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.black87,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      drop,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.black87,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRatingCard() {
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
      child: Column(
        children: [
          const Text(
            "How was your ride?",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _hasRated
                ? "Your rating has been recorded"
                : "Rate your driver to help us improve",
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 16),

          // Rating Stars
          RatingBar.builder(
            initialRating: _selectedRating,
            minRating: 1,
            direction: Axis.horizontal,
            allowHalfRating: false,
            itemCount: 5,
            itemSize: 40,
            ignoreGestures: _hasRated,
            itemPadding: const EdgeInsets.symmetric(horizontal: 4.0),
            itemBuilder: (context, _) => const Icon(
              Icons.star_rounded,
              color: Colors.amber,
            ),
            onRatingUpdate: (rating) {
              setState(() {
                _selectedRating = rating;
              });
            },
          ),

          const SizedBox(height: 8),

          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Text(
              _getSentimentText(_selectedRating),
              key: ValueKey(_selectedRating),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.bfprimarythemeColor2,
              ),
            ),
          ),

          const SizedBox(height: 16),

          if (_hasRated) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle, color: Colors.green.shade600, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    "Rating Submitted! Thank you 🎉",
                    style: TextStyle(
                      color: Colors.green.shade700,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            // Feedback TextField
            Container(
              decoration: BoxDecoration(
                color: AppColors.bfbackgroundColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: TextField(
                controller: _feedbackController,
                maxLines: 3,
                style: const TextStyle(fontSize: 13, color: Colors.black87),
                decoration: const InputDecoration(
                  hintText: "Share your experience or compliment your driver (Optional)...",
                  hintStyle: TextStyle(fontSize: 13, color: Colors.grey),
                  contentPadding: EdgeInsets.all(12),
                  border: InputBorder.none,
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Submit Button
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.bfprimarythemeColor2,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _isSubmittingRating ? null : _submitRating,
                child: _isSubmittingRating
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text(
                        "Submit Rating",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
