import 'package:bookfast_customer/controllers/my_rides_screen_controller.dart';
import 'package:bookfast_customer/models/trip_detail_model.dart';
import 'package:bookfast_customer/ui/screens/app_drawer.dart';
import 'package:bookfast_customer/ui/screens/banner_manager.dart';
import 'package:bookfast_customer/ui/screens/current_ride_detail.dart';
import 'package:bookfast_customer/ui/widgets/app_button_widget.dart';
import 'package:bookfast_customer/ui/widgets/app_text_widget.dart';
import 'package:bookfast_customer/ui/widgets/common_app_bar.dart';
import 'package:bookfast_customer/utils/app_colors.dart';
import 'package:bookfast_customer/utils/app_functions.dart';
import 'package:bookfast_customer/utils/app_images.dart';
import 'package:bookfast_customer/utils/app_strings.dart';
import 'package:bookfast_customer/utils/app_text_styles.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../handlers/session_handler/session_manager.dart';
import '../../models/trip_histroy_model.dart';
import '../widgets/app_common_widgets.dart';
import '../widgets/app_container_widget.dart';
import '../widgets/trip_payment_widget.dart';
import 'home_map_view_screen.dart';

class MyRidesHistoryScreen extends StatefulWidget {
  final bool onlyScheduled;
  const MyRidesHistoryScreen({super.key, this.onlyScheduled = false});

  @override
  State<MyRidesHistoryScreen> createState() => _MyRidesHistoryScreenState();
}

class _MyRidesHistoryScreenState extends State<MyRidesHistoryScreen> {
  final MyRidesHistoryScreenController _controller = Get.put(MyRidesHistoryScreenController());
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      _controller.selectedStatus.value = 0;
      _controller.scrollController = ScrollController();
      _controller.addScrollListener();
      _controller.hitTripHistory(
        callBack: () {},
        limit: widget.onlyScheduled ? 50 : 20,
      );

      final bannerController = Get.put(BannerManagerController());
      bannerController.initSocket();
    });
    super.initState();
  }

  @override
  void dispose() {
    _controller.removeScrollListener();
    super.dispose();
  }

  Future<void> onRefresh() async {
    _controller.myRides.clear();
    _controller.currentPage.value = 1;
    _controller.hasMore.value = true;
    _controller.hitTripHistory(
      callBack: () {},
      limit: widget.onlyScheduled ? 50 : 20,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.bfbackgroundColor, // Modern background
      child: SafeArea(
        child: Scaffold(
          key: _scaffoldKey,
          backgroundColor: Colors.transparent,
          drawer: const AppDrawer(),
          body: Column(
            children: [
              CommonAppBar(
                titleText: widget.onlyScheduled ? 'Upcoming Rides' : AppStrings.strMyRides,
                isTitleCenter: false,
                titleTextColor: Colors.black87,
                backgroundColor: Colors.transparent,
                leadingWidget: IconButton(
                  icon: const Icon(Icons.arrow_back_ios, color: Colors.black87),
                  onPressed: () {
                    Get.back();
                  },
                ),
              ),
              
              // Status Tabs (Pill shaped)
              if (!widget.onlyScheduled)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Row(
                      children: [
                        _statusButton('All Trips', 0),
                        _statusButton('Accepted', 1),
                        _statusButton('Started', 3),
                        _statusButton('Completed', 4),
                        _statusButton('Cancelled', 5)
                      ],
                    ),
                  ),
                ),

              // Rides List
              Expanded(
                child: Obx(() {
                  var rideList = widget.onlyScheduled
                      ? _controller.myRides
                          .where(MyRidesHistoryScreenController.isUpcomingScheduledRide)
                          .toList()
                      : (_controller.selectedStatus.value == 0
                          ? _controller.myRides
                          : _controller.myRides
                              .where((ride) => (ride.status ?? -1) == _controller.selectedStatus.value)
                              .toList());

                  if (rideList.isEmpty && !_controller.hasMore.value && !_controller.isLoading.value) {
                    return AppCommonWidgets.noDataWidget(
                      text: widget.onlyScheduled ? 'No upcoming scheduled rides found' : 'No rides found',
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: onRefresh,
                    color: AppColors.bfprimarythemeColor2,
                    child: ListView.builder(
                      controller: _controller.scrollController,
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      itemCount: rideList.length + 1,
                      itemBuilder: (context, index) {
                        if (index == rideList.length) {
                          return _controller.hasMore.value 
                            ? const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())) 
                            : const SizedBox();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16.0),
                          child: _buildModernRideCard(rideList[index]),
                        );
                      },
                    ),
                  );
                }),
              )
            ],
          ),
        ),
      ),
    );
  }

  String _getRidePaymentLabel(TripHistoryListData ride) {
    final mode = ride.paymentDetail?.customerPaymentMode;
    if (mode == 'wallet') return "Paid via Wallet";
    if (mode == 'wallet_and_cash') return "Wallet + Cash";
    if (mode == 'cash') return "Direct Cash";

    final pm = ride.paymentMethod;
    if (pm == 2 || pm == '2') return "Wallet + Cash";
    if (pm == 1 || pm == '1') return "Paid Online / Wallet";
    if (pm == 0 || pm == '0') return "Cash";
    return "Pending";
  }

  bool _canPayOrUpdateRide(TripHistoryListData ride) {
    if (ride.status != 4 || ride.id == null) return false;
    final pd = ride.paymentDetail;
    if (pd?.paymentSettled == true) return false;
    if ((pd?.walletPaid ?? 0) > 0 || (pd?.cashPaid ?? 0) > 0) return false;
    if (pd?.customerPaymentMode != null && pd!.customerPaymentMode!.isNotEmpty) {
      return false;
    }
    if (ride.paymentMethod == 0 ||
        ride.paymentMethod == '0' ||
        ride.paymentMethod == 1 ||
        ride.paymentMethod == '1' ||
        ride.paymentMethod == 2 ||
        ride.paymentMethod == '2') {
      return false;
    }
    return true;
  }

  // Modern Ride Card UI
  Widget _buildModernRideCard(TripHistoryListData ride) {
    bool showActionButtons = [0, 1, 6, 7, 8, 9].contains(ride.status);
    bool showTrackButton = (ride.status == 1 || ride.status == 3);
    bool hasRated = (ride.customerRating != null && (ride.customerRating ?? 0) > 0);
    bool canRate = (ride.status == 4 && !hasRated);
    bool canPay = _canPayOrUpdateRide(ride);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Ride ID & Status Pill
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.receipt_long, color: AppColors.bfprimarythemeColor2, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      "Ride #${ride.id ?? ''}",
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87),
                    ),
                  ],
                ),
                _buildStatusPill(ride.status ?? 0),
              ],
            ),
          ),
          
          Divider(height: 1, color: Colors.grey.shade100),

          // Address Section (Timeline UI)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    const SizedBox(height: 2),
                    const Icon(Icons.radio_button_checked, size: 16, color: AppColors.bfprimarythemeColor2),
                    Container(height: 35, width: 2, color: Colors.grey.shade300),
                    const Icon(Icons.location_on, size: 18, color: Colors.red),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ride.pickupAddress ?? 'N/A',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.black87),
                        maxLines: 2, overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 18),
                      Text(
                        ride.dropAddress ?? 'N/A',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.black87),
                        maxLines: 2, overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Divider(height: 1, color: Colors.grey.shade100),

          // Explicit Trip Details List
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildDetailRow("Distance", "${ride.distance ?? 0} km"),
                _buildDetailRow("Trip Type", getTripType(ride.tripType)),
                _buildDetailRow("Trip Sub Type", ride.tripSubType == 1 ? "One Way" : "Round Trip"),
                _buildDetailRow("Vehicle Type", getVehicleType(ride.vehicleType)),
                _buildDetailRow("Pickup Date", AppFunctions.convertDateToYYYYMMDDHHMM(ride.pickupDate) ?? 'N/A'),
                if (ride.tripSubType == 2 && ride.returnDateTime != null)
                  _buildDetailRow("Return Date", AppFunctions.convertDateToYYYYMMDDHHMM(ride.returnDateTime) ?? 'N/A'),
                _buildDetailRow("Created At", AppFunctions.convertDateToYYYYMMDDHHMM(ride.createdAt) ?? 'N/A', isLast: true),
              ],
            ),
          ),

          // Cancel Reason (If any)
          if (ride.status == 5 && ride.cancelledReason != null)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(10)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline, color: Colors.red, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "Reason: ${ride.cancelledReason}",
                      style: TextStyle(color: Colors.red.shade800, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          if (ride.status == 5 && ride.cancelledReason != null) const SizedBox(height: 12),

          // Pricing Summary Box
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.bfCardLightBlue,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                if ((ride.driverAllowance ?? 0) > 0)
                  _pricingRow("Driver Allowance", "₹${ride.driverAllowance}"),
                if ((ride.discount ?? 0) > 0) ...[
                  _pricingRow("Subtotal", "₹${(ride.subTotal ?? 0).toStringAsFixed(2)}"),
                  _pricingRow("Discount", "-₹${(ride.discount ?? 0).toStringAsFixed(2)}", isDiscount: true),
                ],
                if ((ride.driverAllowance ?? 0) > 0 || (ride.discount ?? 0) > 0)
                  const Divider(color: Colors.white, thickness: 1.5, height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("Total Amount", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87)),
                    Text(
                      "₹${(ride.total ?? 0).toStringAsFixed(2)}", 
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.bfprimarythemeColor2)
                    ),
                  ],
                ),
                if (ride.status == 4) ...[
                  const SizedBox(height: 8),
                  _pricingRow("Payment Status", _getRidePaymentLabel(ride)),
                  if ((ride.paymentDetail?.walletPaid ?? 0) > 0)
                    _pricingRow(
                      "Paid via Wallet",
                      "₹${ride.paymentDetail!.walletPaid!.toStringAsFixed(2)}",
                      isDiscount: true,
                    ),
                  if ((ride.paymentDetail?.cashPaid ?? 0) > 0 &&
                      ride.paymentDetail?.paymentSettled == true)
                    _pricingRow(
                      "Cash to Pay / Paid",
                      "₹${ride.paymentDetail!.cashPaid!.toStringAsFixed(2)}",
                    ),
                ],
              ],
            ),
          ),
          
          // ── Rating Section (If already rated, show stars & feedback) ──
          if (hasRated)
            _buildRatedSection(ride),

          // Action Buttons
          if (showActionButtons || showTrackButton || canRate || canPay)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  if (canPay)
                    Expanded(
                      child: _actionButton(
                        "Pay Now",
                        () {
                          final double fare = double.tryParse(ride.total?.toString() ?? '0') ?? 0.0;
                          showTripPaymentBottomSheet(
                            context: context,
                            tripId: ride.id!,
                            tripLabel: ride.id.toString(),
                            totalFare: fare,
                            onPaid: () {
                              _controller.hitTripHistory(
                                callBack: () {},
                                showLoader: false,
                                limit: widget.onlyScheduled ? 50 : 20,
                              );
                            },
                          );
                        },
                        outline: canRate,
                      ),
                    ),
                  if (canPay && canRate) const SizedBox(width: 10),
                  if (canRate)
                    Expanded(
                      child: _actionButton("⭐ Rate Ride", () {
                        showRatingDialog(ride);
                      }),
                    ),
                  if (showActionButtons)
                    Expanded(
                      child: _actionButton("Cancel Ride", () {
                        _controller.hitTripCancelReasonsApi(callBack: () {
                          showCancelRideDialog(ride.id!);
                        });
                      }, isDanger: true),
                    ),
                  if (showActionButtons) const SizedBox(width: 10),
                  if (showActionButtons)
                    Expanded(
                      child: _actionButton("Support", () async {
                        String? helpline = await SessionManager.getHelplineNumber();
                        final numberToCall = helpline?.isNotEmpty == true ? helpline : "8817430000";
                        final Uri callUri = Uri.parse("tel:$numberToCall");
                        if (await canLaunchUrl(callUri)) await launchUrl(callUri);
                      }, outline: true),
                    ),
                  if (showActionButtons && showTrackButton) const SizedBox(width: 10),
                  if (showTrackButton)
                    Expanded(
                      child: _actionButton("Track Ride", () {
                        Get.to(CurrentRideDetailScreen(tripId: ride.id.toString()));
                      }),
                    ),
                ],
              ),
            ),
          
          if (!showActionButtons && !showTrackButton && !canRate && !hasRated && !canPay)
            const SizedBox(height: 8),
        ],
      ),
    );
  }

  // Sub-widgets for the Ride Card
  Widget _buildDetailRow(String label, String value, {bool isLast = false}) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13, fontWeight: FontWeight.w500),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(color: Colors.black87, fontSize: 13, fontWeight: FontWeight.w600),
              maxLines: 2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _pricingRow(String label, String value, {bool isDiscount = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
          Text(value, style: TextStyle(color: isDiscount ? Colors.green.shade600 : Colors.black87, fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildStatusPill(int status) {
    String text;
    Color bgColor;
    Color textColor;

    switch (status) {
      case 0: text = "Pending"; bgColor = Colors.orange.shade50; textColor = Colors.orange.shade800; break;
      case 1: text = "Accepted"; bgColor = AppColors.bfCardLightBlue; textColor = AppColors.bfprimarythemeColor2; break;
      case 3: text = "Started"; bgColor = Colors.blue.shade50; textColor = Colors.blue.shade800; break;
      case 4: text = "Completed"; bgColor = Colors.green.shade50; textColor = Colors.green.shade800; break;
      case 5: text = "Cancelled"; bgColor = Colors.red.shade50; textColor = Colors.red.shade800; break;
      case 6: text = "Scheduled"; bgColor = Colors.indigo.shade50; textColor = Colors.indigo.shade800; break;
      default: text = ""; bgColor = Colors.grey.shade100; textColor = Colors.grey.shade700;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(20)),
      child: Text(text, style: TextStyle(color: textColor, fontSize: 11, fontWeight: FontWeight.bold)),
    );
  }

  Widget _actionButton(String title, VoidCallback onTap, {bool outline = false, bool isDanger = false}) {
    Color primaryColor = isDanger ? Colors.red.shade500 : AppColors.bfprimarythemeColor2;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: outline ? Colors.transparent : primaryColor,
          border: outline ? Border.all(color: primaryColor, width: 1.2) : null,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          title, 
          style: TextStyle(
            color: outline ? primaryColor : Colors.white, 
            fontWeight: FontWeight.bold, 
            fontSize: 13
          )
        ),
      ),
    );
  }

  Widget _statusButton(String text, int status) {
    return Obx(() {
      bool isSelected = _controller.selectedStatus.value == status;
      return GestureDetector(
        onTap: () {
          _controller.selectedStatus.value = status;
          _controller.hitTripHistory(callBack: () {});
        },
        child: Container(
          margin: const EdgeInsets.only(right: 10),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.bfprimarythemeColor2 : Colors.white,
            borderRadius: BorderRadius.circular(25),
            border: Border.all(color: isSelected ? AppColors.bfprimarythemeColor2 : Colors.grey.shade300, width: 1.2),
            boxShadow: isSelected 
              ? [BoxShadow(color: AppColors.bfprimarythemeColor2.withOpacity(0.25), blurRadius: 8, offset: const Offset(0, 3))] 
              : [],
          ),
          child: Text(
            text,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: isSelected ? Colors.white : Colors.grey.shade700,
            ),
          ),
        ),
      );
    });
  }

  String getVehicleType(int? type) {
    switch(type) {
      case 1: return "Hatchback";
      case 2: return "Sedan";
      case 3: return "SUV";
      case 4: return "SUV Prime";
      default: return "N/A";
    }
  }

  String getTripType(int? type) {
    switch(type) {
      case 1: return "Local Ride";
      case 3: return "Outstation";
      default: return "Ride";
    }
  }

  void showCancelRideDialog(int tripId) {
    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.warning_amber_rounded, size: 36, color: Colors.red),
              ),
              const SizedBox(height: 16),
              const Text(
                "Cancel Ride",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const SizedBox(height: 8),
              Text(
                "Please select a reason for cancelling your ride.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 13, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 24),
              Obx(() {
                return SizedBox(
                  height: Get.height * 0.35,
                  child: ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: _controller.cancelRideModel.length,
                    itemBuilder: (context, index) {
                      return InkWell(
                        onTap: () {
                          _controller.selectedReason.value = _controller.cancelRideModel[index];
                          _controller.hitCustomerCancelTripApi(
                            tripId: tripId,
                            callBack: () {
                              Get.offAll(const HomeMapViewScreen());
                            }
                          );
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade200),
                            color: AppColors.bfbackgroundColor,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _controller.cancelRideModel[index].reason ?? '',
                                  style: const TextStyle(color: Colors.black87, fontSize: 13, fontWeight: FontWeight.w600),
                                ),
                              ),
                              Icon(Icons.chevron_right, color: Colors.grey.shade400, size: 20)
                            ],
                          ),
                        ),
                      );
                    }
                  ),
                );
              }),
              const SizedBox(height: 16),
              InkWell(
                onTap: () => Get.back(),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Keep Ride',
                    style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  // ── Rated Badge/Section for Read-only Star Display ──
  Widget _buildRatedSection(TripHistoryListData ride) {
    double rating = (ride.customerRating ?? 0).toDouble();
    String? feedback = ride.customerFeedback;

    return Container(
      margin: const EdgeInsets.only(left: 16, right: 16, bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF9E6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFE082), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Icon(Icons.star_rounded, color: Colors.amber, size: 20),
                  SizedBox(width: 6),
                  Text(
                    "Your Rating",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  RatingBarIndicator(
                    rating: rating,
                    itemBuilder: (context, index) => const Icon(
                      Icons.star_rounded,
                      color: Colors.amber,
                    ),
                    itemCount: 5,
                    itemSize: 18.0,
                    direction: Axis.horizontal,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    rating.toStringAsFixed(1),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (feedback != null && feedback.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFFECB3)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.format_quote_rounded, size: 16, color: Colors.amber.shade700),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      feedback,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade800,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Modern Rating & Feedback Dialog ──
  void showRatingDialog(TripHistoryListData ride) {
    double selectedRating = 5.0;
    final TextEditingController feedbackController = TextEditingController();
    bool isSubmitting = false;

    String getSentimentText(double rating) {
      if (rating >= 5.0) return "Excellent! 🌟";
      if (rating >= 4.0) return "Very Good! 😊";
      if (rating >= 3.0) return "Good 🙂";
      if (rating >= 2.0) return "Average 😐";
      return "Poor 😞";
    }

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const SizedBox(width: 24),
                        const Text(
                          "Rate Your Ride",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        InkWell(
                          onTap: () => Navigator.pop(dialogContext),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.close, size: 18, color: Colors.grey.shade600),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Ride #${ride.id ?? ''} • How was your experience?",
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 20),
                    RatingBar.builder(
                      initialRating: selectedRating,
                      minRating: 1,
                      direction: Axis.horizontal,
                      allowHalfRating: false,
                      itemCount: 5,
                      itemSize: 38,
                      itemPadding: const EdgeInsets.symmetric(horizontal: 4.0),
                      itemBuilder: (context, _) => const Icon(
                        Icons.star_rounded,
                        color: Colors.amber,
                      ),
                      onRatingUpdate: (rating) {
                        setDialogState(() {
                          selectedRating = rating;
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Text(
                        getSentimentText(selectedRating),
                        key: ValueKey(selectedRating),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.bfprimarythemeColor2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        "Your Feedback (Optional)",
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.bfbackgroundColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: TextField(
                        controller: feedbackController,
                        maxLines: 3,
                        style: const TextStyle(fontSize: 13, color: Colors.black87),
                        decoration: const InputDecoration(
                          hintText: "Share your experience or comments...",
                          hintStyle: TextStyle(fontSize: 13, color: Colors.grey),
                          contentPadding: EdgeInsets.all(12),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.bfprimarythemeColor2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        onPressed: isSubmitting
                            ? null
                            : () async {
                                if (ride.id == null) return;
                                setDialogState(() {
                                  isSubmitting = true;
                                });
                                final success = await _controller.hitRateTripApi(
                                  tripId: ride.id!,
                                  rating: selectedRating,
                                  feedback: feedbackController.text.trim(),
                                );
                                if (success) {
                                  ride.customerRating = selectedRating;
                                  ride.customerFeedback = feedbackController.text.trim();
                                  _controller.myRides.refresh();
                                  if (dialogContext.mounted) {
                                    Navigator.pop(dialogContext);
                                  }
                                } else {
                                  setDialogState(() {
                                    isSubmitting = false;
                                  });
                                }
                              },
                        child: isSubmitting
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
                ),
              ),
            );
          },
        );
      },
    );
  }
}