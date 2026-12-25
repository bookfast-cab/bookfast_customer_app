import 'dart:async';

import 'package:bookfast_customer/controllers/booking_ride_screen_controller.dart';
import 'package:bookfast_customer/controllers/my_rides_screen_controller.dart';
import 'package:bookfast_customer/controllers/search_drop_location_screen_controller.dart';
import 'package:bookfast_customer/ui/dialogs/cancel_ride_dialog.dart';
import 'package:bookfast_customer/ui/screens/app_drawer.dart';
import 'package:bookfast_customer/ui/screens/banner_manager.dart';
import 'package:bookfast_customer/ui/screens/my_rides_history_screen.dart';
import 'package:bookfast_customer/ui/screens/notificatoin_screen.dart';
import 'package:bookfast_customer/ui/screens/search_drop_location_screen.dart';
import 'package:bookfast_customer/ui/widgets/app_common_widgets.dart';
import 'package:bookfast_customer/utils/app_functions.dart';
import 'package:bookfast_customer/utils/app_strings.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../handlers/session_handler/session_manager.dart';
import '../../models/booking_ride_model.dart';
import '../dialogs/booking_successfull_dialog.dart';
import '../dialogs/comman_searching_dialog.dart';
import '../dialogs/common_alert_dialog.dart';
import '../dialogs/payment_dialog.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_constants.dart';
import '../../utils/app_images.dart';
import 'current_ride_detail.dart';

class HomeMapViewScreen extends StatefulWidget {
  const HomeMapViewScreen({
    super.key,
  });
  @override
  HomeMapViewScreenState createState() => HomeMapViewScreenState();
}

class HomeMapViewScreenState extends State<HomeMapViewScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final BookingRideScreenController _controller = Get.put(BookingRideScreenController());
  final SearchDropLocationController _searchDropLocationController = Get.put(SearchDropLocationController());
  final MyRidesHistoryScreenController _myRidesHistoryScreenController = Get.put(MyRidesHistoryScreenController());
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) async {
      _controller.hitSaveDeviceDetailsApi();

      _controller.loadDrCustomMarkers();

      _controller.getCurrentLocation(callback: () {
        if (_searchDropLocationController.pickAddressController.value.text.isEmpty) {
          _searchDropLocationController.getCurrentLocation(null);
        }
        _controller.hitCustomerGetDashBoardApi(callBack: () {});
      });

      _myRidesHistoryScreenController.hitFetchScheduledRidesCount();

      final bannerController = Get.put(BannerManagerController());
      bannerController.initSocket();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark, // Black status bar icons
      child: Container(
        color: Colors.white,
        child: SafeArea(
          left: true,
          top: true,
          right: true,
          bottom: true,
          child: Scaffold(
            key: _scaffoldKey,
            backgroundColor: Colors.white,
            resizeToAvoidBottomInset: false,
            drawer: const AppDrawer(),
            appBar: AppBar(
              backgroundColor: Colors.white,
              elevation: 0,
              leading: GestureDetector(
                onTap: () => _scaffoldKey.currentState?.openDrawer(),
                child: const Icon(Icons.menu, color: Colors.black, size: 28),
              ),
              centerTitle: true,
              title: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(AppImages.icBookFastLogo1, height: 35),
                ],
              ),
              actions: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  Get.to(() => const NotificationScreen()); // Apni screen ka naam yahan daalein
                },
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Icon(Icons.notifications_none, color: Colors.black, size: 28),
                    Positioned(
                      right: 0,
                      top: 12,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: Colors.blue.shade700,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
            ],
            ),
            body: Column(
              children: [
                // ── Promo Banner ──
                _topPromoBanner(),
                // ── Map (Flexible, fills middle) ──
                Expanded(
                  child: Stack(
                    children: [
                      // Google Map — always rendered immediately with India center.
                      // Camera animates to user location once currentPosition is set.
                      Obx(() {
                        final position = _controller.currentPosition.value;
                        final Set<Marker> markers = {};
                        if (_searchDropLocationController.pickLat.value != 0.0 &&
                            _searchDropLocationController.pickLng.value != 0.0) {
                          markers.add(Marker(
                            markerId: const MarkerId('pickLocation'),
                            position: LatLng(
                              _searchDropLocationController.pickLat.value,
                              _searchDropLocationController.pickLng.value,
                            ),
                          ));
                          
                        }
                        if (_controller.selectedMarker.value != null) {
                          markers.add(_controller.selectedMarker.value!);
                        }
                        markers.addAll(_controller.driverMarkers);

                        return GoogleMap(
                          onMapCreated: _controller.onMapCreated,
                          initialCameraPosition: position != null
                              ? CameraPosition(
                                  target: LatLng(position.latitude, position.longitude),
                                  zoom: 14.0,
                                )
                              : const CameraPosition(
                                  target: LatLng(20.5937, 78.9629), // India center fallback
                                  zoom: 5.0,
                                ),
                          markers: markers,
                          polylines: _controller.polyline.value != null ? {_controller.polyline.value!} : {},
                          zoomControlsEnabled: false,
                          myLocationEnabled: true,
                          myLocationButtonEnabled: false, // we show our own recenter button
                          mapToolbarEnabled: false,
                        );
                      }),

                      // ── Location Card (Overlay on Map) ──
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: _locationCard(),
                      ),

                      // ── Upcoming Rides Button (bottom-left of the map) ──
                      Positioned(
                        bottom: 16,
                        left: 16,
                        child: _upcomingRidesButton(),
                      ),

                      // ── Map Floating Controls (Recenter & Customer Support) ──
                      Positioned(
                        bottom: 16,
                        right: 16,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            // Recenter / Loader button
                            Obx(() {
                              final isLocating = _controller.currentPosition.value == null;
                              return AnimatedSwitcher(
                                duration: const Duration(milliseconds: 300),
                                child: isLocating
                                    // Spinner while location is being fetched
                                    ? Container(
                                        key: const ValueKey('loader'),
                                        width: 38,
                                        height: 38,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withOpacity(0.15),
                                              blurRadius: 6,
                                              offset: const Offset(0, 2),
                                            )
                                          ],
                                        ),
                                        child: const Padding(
                                          padding: EdgeInsets.all(9.0),
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.2,
                                            valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                                          ),
                                        ),
                                      )
                                    // Recenter button after location is ready
                                    : GestureDetector(
                                        key: const ValueKey('recenter'),
                                        onTap: () {
                                          final pos = _controller.currentPosition.value;
                                          if (pos != null) {
                                            _controller.mapController?.animateCamera(
                                              CameraUpdate.newCameraPosition(
                                                CameraPosition(
                                                  target: LatLng(pos.latitude, pos.longitude),
                                                  zoom: 17.0,
                                                ),
                                              ),
                                            );
                                          }
                                        },
                                        child: Container(
                                          width: 38,
                                          height: 38,
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            shape: BoxShape.circle,
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withOpacity(0.15),
                                                blurRadius: 6,
                                                offset: const Offset(0, 2),
                                              )
                                            ],
                                          ),
                                          child: const Icon(
                                            Icons.my_location,
                                            color: Colors.blue,
                                            size: 20,
                                          ),
                                        ),
                                      ),
                              );
                            }),

                            // Customer Support Floating Button (placed below recenter button, no overlap)
                            Obx(() {
                              bool showFloatingButton = _myRidesHistoryScreenController.myRides
                                  .any((ride) => (ride.status ?? 0) == 0);
                              if (!showFloatingButton) return const SizedBox.shrink();
                              return Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: FloatingActionButton(
                                    heroTag: "home_customer_support_fab",
                                    elevation: 4,
                                    backgroundColor: AppColors.bfPrimaryColor,
                                    onPressed: () async {
                                      String? helpline = await SessionManager.getHelplineNumber();
                                      final numberToCall = helpline?.isNotEmpty == true ? helpline : "8817430000";
                                      final Uri callUri = Uri.parse("tel:$numberToCall");
                                      if (await canLaunchUrl(callUri)) {
                                        await launchUrl(callUri);
                                      } else {
                                        print("Could not launch $callUri");
                                      }
                                    },
                                    child: Image.asset(AppImages.icCustomerService, width: 22, height: 22),
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // ── Bottom Panel ──
                _buildBottomPanel(),
              ],
            ),
          ),
        ),
      )
    );
  }

  Widget _topPromoBanner() {
    return Obx(() {
      var banners = _controller.dashboardData.value?.promotionalBanners;
      return PromoBannerSlider(banners: banners);
    });
  }

  // Compact Location card shown above the map
  Widget _locationCard() {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.07),
            blurRadius: 10,
            spreadRadius: 1,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Dot-line-pin column
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: Colors.blue.shade700,
                  shape: BoxShape.circle,
                ),
              ),
              Container(
                height: 20,
                width: 1.5,
                margin: const EdgeInsets.symmetric(vertical: 2),
                color: Colors.grey.shade400,
              ),
              const Icon(Icons.location_on, color: Colors.red, size: 16),
            ],
          ),
          const SizedBox(width: 10),
          // Text column
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ─── PICKUP LOCATION CLICK AREA ───
                InkWell(
                  onTap: () {
                    _searchDropLocationController.isFromBookingScreen.value = false;
                    Get.to(() => const SearchDropLocationScreen())?.then((_) {
                      _controller.hitCustomerGetDashBoardApi(callBack: () {});
                      if (_searchDropLocationController.dropAddressController.value.text.isNotEmpty) {
                        _controller.polyline.refresh();
                        _controller.hitCheckFareApi(callBack: () {
                          openFareBottomSheet(Get.context!);
                        });
                      }
                    });
                  },
                  child: Container(
                    width: double.infinity,
                    color: Colors.transparent, 
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("PICKUP LOCATION",
                            style: TextStyle(color: Colors.grey, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 0.4)),
                        const SizedBox(height: 1),
                        Obx(() {
                          return ValueListenableBuilder<TextEditingValue>(
                            valueListenable: _searchDropLocationController.pickAddressController.value,
                            builder: (context, value, child) {
                              String pickText = value.text;
                              if (pickText.isEmpty) pickText = "Fetching location...";
                              return Text(
                                pickText,
                                style: const TextStyle(color: Colors.black87, fontSize: 12, fontWeight: FontWeight.w600),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              );
                            },
                          );
                        }),
                      ],
                    ),
                  ),
                ),
                
                const Divider(height: 8),
                
                // ─── DROP LOCATION CLICK AREA ───
                InkWell(
                  onTap: () {
                    _searchDropLocationController.isFromBookingScreen.value = false;
                    Get.to(() => const SearchDropLocationScreen())?.then((_) {
                      _controller.hitCustomerGetDashBoardApi(callBack: () {});
                      if (_searchDropLocationController.dropAddressController.value.text.isNotEmpty) {
                        _controller.polyline.refresh();
                        _controller.hitCheckFareApi(callBack: () {
                          openFareBottomSheet(Get.context!);
                        });
                      }
                    });
                  },
                  child: Container(
                    width: double.infinity,
                    color: Colors.transparent, 
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("DROP LOCATION?",
                            style: TextStyle(color: Colors.grey, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 0.4)),
                        const SizedBox(height: 1),
                        Obx(() {
                          return ValueListenableBuilder<TextEditingValue>(
                            valueListenable: _searchDropLocationController.dropAddressController.value,
                            builder: (context, value, child) {
                              String dropText = value.text;
                              if (dropText.isEmpty) dropText = "Enter drop location";
                              return Text(
                                dropText,
                                style: TextStyle(
                                  color: dropText == "Enter drop location" ? Colors.black45 : Colors.black87,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              );
                            },
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Target icon
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.my_location, color: Colors.black54, size: 16),
          ),
        ],
      ),
    );
  }

  // Upcoming rides animated button on the bottom-left of the map
  Widget _upcomingRidesButton() {
    return Obx(() {
      final total = _myRidesHistoryScreenController.upcomingRidesCount.value;
      return UpcomingRidesAnimatedPill(
        count: total,
        onTap: () {
          Get.to(() => const MyRidesHistoryScreen(onlyScheduled: true))?.then((_) {
            _myRidesHistoryScreenController.hitFetchScheduledRidesCount();
          });
        },
      );
    });
  }
  
  Widget _buildBottomPanel() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, -4),
          )
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Trip types
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _tripOption(1, "Daily", "For local travel", AppImages.icDaily),
              _tripOption(2, "Rental", "By the hour/day", AppImages.icRental),
              _tripOption(3, "Outstation", "Intercity travel", AppImages.icOutStation),
            ],
          ),
          const SizedBox(height: 8),
          // Choose your ride header
          const Text("Choose your ride",
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87)),
          const SizedBox(height: 6),
          // Vehicle list
          Obx(() {
            double distance = _controller.bookingRideModel.value.data?.km ?? 0.0;
            final _ = _controller.dashboardData.value;
            return SizedBox(
              height: 76,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  if (distance < 35)
                    _vehicleOption('Bike', 6, Image.asset(AppImages.icBike, height: 26), "1 Seats"),
                  if (distance < 35) const SizedBox(width: 8),
                  
                  if (distance < 35)
                    _vehicleOption('Auto', 5, Image.asset(AppImages.icAuto, height: 26), "3 Seats"),
                  if (distance < 35) const SizedBox(width: 8),

                  if (distance <= 35)
                    _vehicleOption(AppStrings.strHatchback, 1, Image.asset(AppImages.icHatchback, height: 26), "4 Seats"),
                  if (distance <= 35) const SizedBox(width: 8),
                  
                  _vehicleOption(AppStrings.strSedan, 2, Image.asset(AppImages.icSedan, height: 26), "4 Seats"),
                  const SizedBox(width: 8),
                  _vehicleOption(AppStrings.strSUV, 3, Image.asset(AppImages.icSuv, height: 26), "6 Seats"),
                  const SizedBox(width: 8),
                  _vehicleOption(AppStrings.strSUVPrime, 4, Image.asset(AppImages.imgSuvPrime, height: 26), "6 Seats"),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _tripOption(int index, String title, String subtitle, String iconImage) {
    return Obx(() {
      bool isSelected = _controller.selectedTripTypeIndex.value == index;
      return GestureDetector(
        onTap: () {
          if (index == 2) {
            Get.dialog(
              AlertDialog(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                title: const Text("Coming Soon", style: TextStyle(fontWeight: FontWeight.bold)),
                content: const Text("BookFast Rental service will start soon!"),
                actions: [
                  TextButton(
                    onPressed: () => Get.back(),
                    child: const Text("OK", style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            );
          } else {
            _controller.selectTripType(index);
          }
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedScale(
                  scale: isSelected ? 1.12 : 1.0,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                  child: Image.asset(iconImage, height: 68, fit: BoxFit.contain), // 80 -> 68 (Balanced size)
                ),
                if (isSelected)
                  Positioned(
                    top: -4,
                    right: -8,
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.check_circle, color: Colors.blue.shade700, size: 20),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4), // 6 -> 4
            Text(title,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.blue.shade700 : Colors.black87,
                )),
            Text(subtitle, style: const TextStyle(fontSize: 10, color: Colors.grey)),
          ],
        ),
      );
    });
  }

  Widget _vehicleOption(String title, int index, Image image, String seats, {bool? comingsoon}) {
    return Obx(() {
      final bool isDisabled = comingsoon ?? _controller.isVehicleDisabled(index);
      bool isSelected = _controller.selectedVehicleTypeIndex.value == index && !isDisabled;
      return GestureDetector(
        onTap: () {
          if (isDisabled) {
            AppCommonWidgets.showAppToast("Coming soon...");
            return;
          }

          _controller.selectVehicleType(index);
          if (_searchDropLocationController.dropAddressController.value.text.isNotEmpty) {
            _controller.hitCheckFareApi(callBack: () {
              if (Get.isBottomSheetOpen ?? false) {
                Get.back();
              }
              Future.delayed(const Duration(milliseconds: 300), () {
                openFareBottomSheet(Get.context!);
              });
            });
          }
        },
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 95,
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
              decoration: BoxDecoration(
                color: isDisabled ? Colors.grey.shade200 : Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isSelected ? Colors.blue.shade700 : Colors.grey.shade300,
                  width: isSelected ? 1.8 : 1,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: isDisabled
                            ? Colors.grey.shade500
                            : (isSelected ? Colors.blue.shade700 : Colors.black87),
                      )),
                  const SizedBox(height: 3),
                  Opacity(opacity: isDisabled ? 0.4 : 1.0, child: image),
                  const SizedBox(height: 3),
                  Text(seats,
                      style: TextStyle(
                        fontSize: 8.5,
                        color: isDisabled ? Colors.grey.shade400 : Colors.grey,
                      )),
                ],
              ),
            ),
            if (isDisabled)
              Positioned(
                bottom: 4,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.redAccent,
                    borderRadius: BorderRadius.circular(6),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 2,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: const Text("Coming Soon", 
                    style: TextStyle(fontSize: 7, color: Colors.white, fontWeight: FontWeight.bold)
                  ),
                ),
              ),
          ],
        ),
      );
    });
  }
  // ------ MODERN FARE BOTTOM SHEET (1st UI layout + 2nd UI Confetti and Confirm Logic) ------

  void openFareBottomSheet(BuildContext context) {
    final ConfettiController controllerCenter = ConfettiController(duration: const Duration(seconds: 2));
    BookingRideData? initialRideData = _controller.bookingRideModel.value.data;
    _controller.isDateTimeSelected.value = false;
    _controller.isTripDateSelected.value = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Obx(() {
          final rideData = initialRideData;
          return Container(
            height: MediaQuery.of(context).size.height * 0.85, 
            decoration: const BoxDecoration(
              color: Color(0xFFF7F8FA), 
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Stack(
              children: [
                Column(
                  children: [
                    // Header (Drag handle + Title)
                    Container(
                      padding: const EdgeInsets.only(top: 12, bottom: 16),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                      ),
                      child: Column(
                        children: [
                          Center(
                            child: Container(
                              width: 40,
                              height: 5,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade300,
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            "Review Journey",
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                          ),
                        ],
                      ),
                    ),
                    
                    // Scrollable Content
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Main Fare Breakdown Card
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.grey.shade200),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.02),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4)
                                  )
                                ]
                              ),
                              child: Column(
                                children: [
                                  if (rideData != null)
                                    _modernFareRow("Total Distance", "${(rideData.km ?? 0.0).toStringAsFixed(2)} km", Icons.route, iconColor: Colors.blue),
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 8.0),
                                    child: Divider(height: 1, color: Color(0xFFEEEEEE)),
                                  ),
                                  if (rideData != null)
                                    _modernFareRow("Base Fare", "₹${rideData.baseFare ?? '0'}", Icons.monetization_on_outlined),
                                  if (rideData != null && (rideData.driverAllowance ?? 0) > 0)
                                    _modernFareRow("Driver Allowance", "₹${rideData.driverAllowance}", Icons.person_outline),
                                  if (rideData != null)
                                    _modernFareRow("Price per km", "₹${(rideData.pricePerKm ?? 0.0).toStringAsFixed(2)}", Icons.speed),
                                  if (rideData != null && (rideData.tollTax ?? 0.0) > 0)
                                    _modernFareRow("Toll Tax", "₹${rideData.tollTax}", Icons.add_road),
                                  if (rideData != null && (rideData.gst?.amount ?? 0.0) > 0)
                                    _modernFareRow(rideData.gst?.title ?? "Tax", "₹${rideData.gst?.amount}", Icons.receipt_long),
                                  if (rideData != null && (rideData.discount ?? 0.0) > 0)
                                    _modernFareRow("Coupon Discount", "-₹${rideData.discount}", Icons.local_offer, valueColor: Colors.green, iconColor: Colors.green),
                                  
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 12.0),
                                    child: DottedBorderLine(),
                                  ),
                                  if (rideData != null)
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text("Total Payable", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                        Text("₹${(rideData.totalFare ?? 0.0).toStringAsFixed(2)}", 
                                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.bfprimarythemeColor2)),
                                      ],
                                    )
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Date Time Schedule (if active)
                            if (_controller.isDateTimeSelected.value)
                              InkWell(
                                onTap: () {
                                  _selectDateTime(context, (selected) {
                                    _controller.selectedDateTime.value = selected;
                                  });
                                },
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 16),
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: AppColors.bfprimarythemeColor2.withOpacity(0.05),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: AppColors.bfprimarythemeColor2.withOpacity(0.3))
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(Icons.calendar_month, color: AppColors.bfprimarythemeColor2, size: 24),
                                      const SizedBox(width: 12),
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text("Scheduled Departure", style: TextStyle(fontSize: 12, color: Colors.black54)),
                                          Text(
                                            AppFunctions.convertDateToYYYYMMDDHHMM2(_controller.selectedDateTime.value),
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                          ),
                                        ],
                                      ),
                                      const Spacer(),
                                      const Icon(Icons.edit, size: 18, color: Colors.black54)
                                    ],
                                  ),
                                ),
                              ),

                            _vehicleDetailSection(_controller.selectedVehicleTypeIndex.value),
                            const SizedBox(height: 16),

                            // Coupons Section
                            if (_controller.couponList.isNotEmpty) ...[
                              const Text("Available Offers", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 12),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                physics: const BouncingScrollPhysics(),
                                child: Row(
                                  children: _controller.couponList.map((coupon) {
                                    final isApplied = _controller.appliedCouponCode.value == coupon.code;
                                    return Container(
                                      margin: const EdgeInsets.only(right: 12),
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: isApplied ? AppColors.bfprimarythemeColor2.withOpacity(0.05) : Colors.white,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: isApplied ? AppColors.bfprimarythemeColor2 : Colors.grey.shade300,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(8),
                                            decoration: BoxDecoration(
                                              color: isApplied ? AppColors.bfprimarythemeColor2 : Colors.grey.shade100,
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(Icons.local_offer, size: 16, color: isApplied ? Colors.white : Colors.grey.shade600),
                                          ),
                                          const SizedBox(width: 12),
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '${coupon.discountValue ?? ''}${coupon.discountType == 'percentage' ? '% Off' : ' Flat Off'}',
                                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                                              ),
                                              Text(coupon.code ?? '', style: const TextStyle(fontSize: 12, color: Colors.black54)),
                                            ],
                                          ),
                                          const SizedBox(width: 20),
                                          GestureDetector(
                                            onTap: () async {
                                              final alreadyApplied = coupon.alreadyApplied == true;
                                              final isLocked = _controller.isCouponAppliedAndLocked.value;
                                              final isSameCode = (_controller.appliedCouponCode.value) == (coupon.code ?? '');
                                              
                                              if (alreadyApplied || isLocked || isSameCode) return;

                                              await _controller.hitCheckFareApi(
                                                couponCode: coupon.code,
                                                showCouponMessage: true,
                                                callBack: () {
                                                  final bookingData = _controller.bookingRideModel.value.data;
                                                  if (bookingData?.couponData == null || bookingData?.couponData?.isCouponApplicable == false) {
                                                    return;
                                                  }
                                                  _controller.appliedCouponCode.value = coupon.code ?? '';
                                                  controllerCenter.play();
                                                  Get.back();
                                                  openFareBottomSheet(Get.context!);
                                                },
                                              );
                                            },
                                            child: Text(
                                              isApplied ? 'APPLIED' : 'APPLY',
                                              style: TextStyle(
                                                color: (coupon.alreadyApplied == true || _controller.isCouponAppliedAndLocked.value)
                                                    ? Colors.grey
                                                    : AppColors.bfprimarythemeColor2, 
                                                fontSize: 13, 
                                                fontWeight: FontWeight.bold
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                              const SizedBox(height: 20),
                            ],

                            // Payment Method Row
                            const Text("Payment", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 12),
                            InkWell(
                              onTap: () {
                                showDialog(
                                  context: context,
                                  builder: (_) => CommonPaymentDialogWidget(controller: _controller),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.grey.shade200),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(color: Colors.blue.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                                      child: Icon(
                                        _controller.paymentMethod.value == 0 ? Icons.money : Icons.credit_card,
                                        color: Colors.blue,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        _controller.paymentMethod.value == 0 ? 'Cash' : 'Online Payment', 
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)
                                      )
                                    ),
                                    const Text("Change", style: TextStyle(color: Colors.blue, fontWeight: FontWeight.w600, fontSize: 13)),
                                    const SizedBox(width: 4),
                                    const Icon(Icons.arrow_forward_ios, size: 12, color: Colors.blue),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ),
                    
                    // Fixed Bottom Action Bar
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))]
                      ),
                      child: SafeArea(
                        top: false,
                        child: Row(
                          children: [
                            if (rideData != null && (rideData.tripSubType == 1 || (rideData.tripType ?? 1) == 3))
                              Expanded(
                                flex: 1,
                                child: _actionButton("Schedule", () {
                                  _selectDateTime(context, (selectedDateTime) {
                                    _controller.selectedDateTime.value = selectedDateTime;
                                    _controller.isDateTimeSelected.value = true;
                                    if (_controller.dashboardData.value.activeTrip?.status == 0 ||
                                        _controller.dashboardData.value.activeTrip?.status == 1 ||
                                        _controller.dashboardData.value.activeTrip?.status == 3) {
                                      AppCommonWidgets.showAppToast('Already have a booking');
                                      return;
                                    }
                                    _controller.hitConfirmBookingApi(callBack: (tripId) {
                                      _controller.isDateTimeSelected.value = false;
                                      if (Navigator.of(context).canPop()) {
                                        Navigator.of(context).pop();
                                      }
                                      _resetHomeAfterBooking();
                                      showSuccessBookingDialog(isScheduled: true, tripId: tripId);
                                    });
                                  });
                                }, outline: true),
                              ),
                            if (rideData != null && (rideData.tripSubType == 1 || (rideData.tripType ?? 1) == 3)) const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: _actionButton("Confirm Ride", () {
                                // Old UI exact confirmation logic ported to the new button style
                                if (_controller.dashboardData.value.activeTrip?.status == 1) {
                                  AppCommonWidgets.showAppToast('Already have a booking');
                                  return;
                                }

                                if ((rideData?.tripType ?? 1) == 1 || ((rideData?.tripType ?? 1) == 3 && _controller.isDateTimeSelected.value)) {
                                  _controller.isDateTimeSelected.value = false;
                                  _controller.hitConfirmBookingApi(callBack: (String tripId) {
                                    if (_isBookedRideScheduled()) {
                                      if (Navigator.of(context).canPop()) {
                                        Navigator.of(context).pop();
                                      }
                                      _resetHomeAfterBooking();
                                      showSuccessBookingDialog(isScheduled: true, tripId: tripId);
                                      return;
                                    }

                                    Get.dialog(
                                      CommonSearchingDialog(
                                        title: 'Please wait...',
                                        description: 'We are searching the nearest driver for you.',
                                        barrierDismissible: false,
                                        onCancel: () {
                                          if (tripId.isNotEmpty) {
                                            Get.dialog(CancelRideDialog(
                                              tripId: tripId,
                                              onCancelClick: (_) {
                                                Get.offAll(const HomeMapViewScreen());
                                              },
                                            ));
                                          }
                                        },
                                        onRideAccepted: () {
                                          Navigator.pushAndRemoveUntil(
                                            Get.overlayContext!,
                                            MaterialPageRoute(builder: (context) => CurrentRideDetailScreen(tripId: tripId)),
                                            (route) => false,
                                          );
                                        },
                                      ),
                                      barrierDismissible: false,
                                    );
                                  });
                                } else if ((rideData?.tripType ?? 1) == 3) {
                                  _controller.hitConfirmBookingApi(callBack: (String id) {
                                    _controller.isDateTimeSelected.value = false;
                                    if (_isBookedRideScheduled()) {
                                      if (Navigator.of(context).canPop()) {
                                        Navigator.of(context).pop();
                                      }
                                      _resetHomeAfterBooking();
                                      showSuccessBookingDialog(isScheduled: true, tripId: id);
                                    } else {
                                      showSuccessBookingDialog(isScheduled: false, tripId: id);
                                    }
                                  });
                                }
                              }),
                            ),
                          ],
                        ),
                      ),
                    )
                  ],
                ),
                // Confetti overlay on top of the bottom sheet
                Align(
                  alignment: Alignment.topCenter,
                  child: ConfettiWidget(
                    confettiController: controllerCenter,
                    blastDirectionality: BlastDirectionality.explosive,
                    shouldLoop: false,
                    colors: const [
                      Colors.green,
                      Colors.blue,
                      Colors.pink,
                      Colors.orange,
                      Colors.purple
                    ],
                  ),
                ),
              ],
            ),
          );
        });
      },
    );
  }

  String getVehicleType(int? type) {
    return type == 1 ? "Hatchback" : type == 2 ? "Sedan" : type == 3 ? "SUV" : type == 4 ? "SUV Prime" : "";
  }

  Widget _modernFareRow(String label, String value, IconData icon, {Color? valueColor, Color? iconColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        children: [
          Icon(icon, size: 18, color: iconColor ?? Colors.grey.shade500),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: TextStyle(color: Colors.grey.shade700, fontSize: 14, fontWeight: FontWeight.w500))),
          Text(value, style: TextStyle(color: valueColor ?? Colors.black87, fontSize: 14, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _vehicleDetailSection(int selectedIndex) {
    final vehicleData = _controller.vehicleDetailsMap[selectedIndex];
    if (vehicleData == null) return const SizedBox.shrink();
    final vehicles = vehicleData["vehicles"] as List;
    String bagInfo = "";
    String passengerInfo = "";

    switch (selectedIndex) {
      case 1: bagInfo = "2 Bags"; passengerInfo = "3 Seats"; break;
      case 2: bagInfo = "3 Bags"; passengerInfo = "4 Seats"; break;
      case 3: bagInfo = "6 Bags"; passengerInfo = "6 Seats"; break;
      case 4: bagInfo = "7 Bags"; passengerInfo = "7 Seats"; break;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(getVehicleType(selectedIndex), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              Row(
                children: [
                  _buildFeaturePill(Icons.work_outline, bagInfo),
                  const SizedBox(width: 8),
                  _buildFeaturePill(Icons.person_outline, passengerInfo),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: vehicles.map<Widget>((v) {
                return Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Column(
                    children: [
                      Container(
                        height: 45,
                        width: 80,
                        alignment: Alignment.center,
                        child: Image.asset(v["image"], fit: BoxFit.contain),
                      ),
                      const SizedBox(height: 8),
                      Text(v["name"], style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.w600)),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturePill(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(6)),
      child: Row(
        children: [
          Icon(icon, size: 14, color: Colors.grey.shade700),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade800)),
        ],
      ),
    );
  }

  Widget _actionButton(String title, VoidCallback onTap, {bool outline = false}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: outline ? Colors.white : AppColors.bfprimarythemeColor2,
          border: outline ? Border.all(color: Colors.grey.shade300, width: 1.5) : null,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          title, 
          style: TextStyle(
            color: outline ? Colors.black87 : Colors.white, 
            fontWeight: FontWeight.bold, 
            fontSize: 16
          )
        ),
      ),
    );
  }

  void _selectDateTime(BuildContext context, Function(DateTime) onDateTimeSelected) async {
    DateTime now = DateTime.now();
    DateTime minDateTime = now.add(const Duration(minutes: 30));

    DateTime? selectedDate = await showDatePicker(
      context: context,
      initialDate: minDateTime,
      firstDate: now,
      lastDate: now.add(const Duration(days: 30)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.bfprimarythemeColor2,
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (selectedDate != null) {
      bool isToday = selectedDate.year == now.year && selectedDate.month == now.month && selectedDate.day == now.day;
      TimeOfDay initialTime = isToday ? TimeOfDay.fromDateTime(minDateTime) : const TimeOfDay(hour: 9, minute: 0);

      TimeOfDay? selectedTime = await showTimePicker(
        context: context,
        initialTime: initialTime,
        builder: (BuildContext context, Widget? child) {
          return Theme(
            data: Theme.of(context).copyWith(
              colorScheme: ColorScheme.light(
                primary: AppColors.bfprimarythemeColor2,
              )
            ),
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
              child: child!,
            ),
          );
        },
      );

      if (selectedTime != null) {
        DateTime finalDateTime = DateTime(
          selectedDate.year, selectedDate.month, selectedDate.day,
          selectedTime.hour, selectedTime.minute,
        );

        if (isToday && finalDateTime.isBefore(minDateTime)) {
          Get.dialog(CommonAlertDialog(
            description: "Please select a time at least 30 minutes from now.",
            okCallback: () => Get.back(),
          ));
          return;
        }

        _controller.selectedDateTime.value = finalDateTime;
        _controller.isTripDateSelected.value = true;
        onDateTimeSelected(finalDateTime);
      }
    }
  }

  bool _isBookedRideScheduled() {
    final bookedData = _controller.bookingRideModel.value.data;
    final int? bookedStatus = bookedData?.status != null
        ? int.tryParse(bookedData!.status.toString())
        : null;
    return bookedData?.isScheduled == 1 ||
        bookedData?.isScheduled == '1' ||
        bookedData?.isScheduled == true ||
        bookedStatus == AppConstants.statusScheduled;
  }

  void _resetHomeAfterBooking() {
    _searchDropLocationController.dropAddressController.value.clear();
    _searchDropLocationController.dropLat.value = 0.0;
    _searchDropLocationController.dropLng.value = 0.0;
    _controller.polyline.value = null;
    _controller.selectedMarker.value = null;
    _controller.isDateTimeSelected.value = false;
    _controller.isTripDateSelected.value = false;
    _myRidesHistoryScreenController.hitFetchScheduledRidesCount();
  }

  void showSuccessBookingDialog({bool isScheduled = false, String? tripId}) {
    Get.dialog(
        BookingSuccessfullDialog(
          buttonTitle: "OK",
          homeCallback: () {
            if (isScheduled) {
              Get.back();
              _resetHomeAfterBooking();
              AppCommonWidgets.showAppToast("Your ride is scheduled. Please wait");
              return;
            }
            if (tripId != null && tripId.isNotEmpty) {
              Navigator.pushAndRemoveUntil(
                Get.overlayContext!,
                MaterialPageRoute(
                  builder: (BuildContext context) => CurrentRideDetailScreen(tripId: tripId),
                ),
                (route) => false,
              );
              return;
            }
            _controller.hitCustomerGetDashBoardApi(callBack: () {
              final activeTrip = _controller.dashboardData.value.activeTrip;
              if (activeTrip != null && activeTrip.id != null) {
                Navigator.pushAndRemoveUntil(
                  Get.overlayContext!,
                  MaterialPageRoute(
                    builder: (BuildContext context) =>
                        CurrentRideDetailScreen(tripId: activeTrip.id.toString()),
                  ),
                  (route) => false,
                );
              } else {
                Get.back();
                _resetHomeAfterBooking();
                AppCommonWidgets.showAppToast("Your ride is scheduled. Please wait");
              }
            });
          },
          trackOrderCallback: () {},
        ),
        barrierDismissible: false);
  }
}

// A helper widget for the dashed line in the fare summary card
class DottedBorderLine extends StatelessWidget {
  const DottedBorderLine({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(300 ~/ 5, (index) => Expanded(
        child: Container(
          color: index % 2 == 0 ? Colors.transparent : Colors.grey.shade300,
          height: 1.5,
        ),
      )),
    );
  }
}
class PromoBannerSlider extends StatefulWidget {
  final List<dynamic>? banners;
  const PromoBannerSlider({super.key, this.banners});

  @override
  State<PromoBannerSlider> createState() => _PromoBannerSliderState();
}

class _PromoBannerSliderState extends State<PromoBannerSlider> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    if (widget.banners == null || widget.banners!.isEmpty) return;
    _timer = Timer.periodic(const Duration(seconds: 7), (Timer timer) {
      if (_currentPage < widget.banners!.length - 1) {
        _currentPage++;
      } else {
        _currentPage = 0;
      }

      if (_pageController.hasClients) {
        _pageController.animateToPage(
          _currentPage,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeIn,
        );
      }
    });
  }

  @override
  void didUpdateWidget(covariant PromoBannerSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.banners?.length != widget.banners?.length) {
      _startTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.banners == null || widget.banners!.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 120, // slightly larger to accommodate margin
          child: PageView(
            controller: _pageController,
            onPageChanged: (int page) {
              setState(() {
                _currentPage = page;
              });
            },
            children: widget.banners!.map((banner) {
              return _buildDynamicBanner(banner);
            }).toList(),
          ),
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.banners!.length, (index) {
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: _currentPage == index ? 16 : 8,
              height: 4,
              decoration: BoxDecoration(
                color: _currentPage == index ? Colors.blue.shade700 : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            );
          }),
        ),
        const SizedBox(height: 4),
      ],
    );
  }

  Widget _buildDynamicBanner(dynamic banner) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        image: DecorationImage(
          image: NetworkImage(banner.imageUrl ?? ""),
          fit: BoxFit.fill,
        )
      ),
      child: GestureDetector(
        onTap: () async {
          if (banner.link != null && banner.link!.isNotEmpty) {
            final Uri url = Uri.parse(banner.link!);
            if (await canLaunchUrl(url)) {
              await launchUrl(url);
            }
          }
        },
      )
    );
  }
}

class UpcomingRidesAnimatedPill extends StatefulWidget {
  final int count;
  final VoidCallback onTap;

  const UpcomingRidesAnimatedPill({
    super.key,
    required this.count,
    required this.onTap,
  });

  @override
  State<UpcomingRidesAnimatedPill> createState() => _UpcomingRidesAnimatedPillState();
}

class _UpcomingRidesAnimatedPillState extends State<UpcomingRidesAnimatedPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.04).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    _glowAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    if (widget.count > 0) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant UpcomingRidesAnimatedPill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.count > 0 && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (widget.count == 0 && _controller.isAnimating) {
      _controller.stop();
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool hasRides = widget.count > 0;
    const Color primaryColor = AppColors.bfprimarythemeColor2;

    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final double glow = hasRides ? _glowAnimation.value : 0.0;
          final double scale = hasRides ? _scaleAnimation.value : 1.0;

          return Transform.scale(
            scale: scale,
            alignment: Alignment.centerLeft,
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: hasRides
                      ? primaryColor.withValues(alpha: 0.5 + 0.35 * glow)
                      : Colors.grey.shade300,
                  width: hasRides ? 1.5 : 1.0,
                ),
                boxShadow: [
                  if (hasRides)
                    BoxShadow(
                      color: primaryColor.withValues(alpha: 0.20 + 0.25 * glow),
                      blurRadius: 8 + 6 * glow,
                      spreadRadius: 1 + 1.5 * glow,
                      offset: const Offset(0, 2),
                    ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.10),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Icon Circle
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: hasRides
                          ? primaryColor.withValues(alpha: 0.12)
                          : Colors.grey.shade100,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(
                        Icons.directions_car_rounded,
                        size: 15,
                        color: hasRides ? primaryColor : Colors.grey.shade700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Label: "Upcoming Rides"
                  Text(
                    "Upcoming Rides",
                    style: TextStyle(
                      color: hasRides ? primaryColor : Colors.black87,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.1,
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Counter badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    constraints: const BoxConstraints(minWidth: 18),
                    decoration: BoxDecoration(
                      color: hasRides ? primaryColor : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: hasRides
                          ? [
                              BoxShadow(
                                color: primaryColor.withValues(alpha: 0.4),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              )
                            ]
                          : [],
                    ),
                    child: Center(
                      child: Text(
                        "${widget.count}",
                        style: TextStyle(
                          color: hasRides ? Colors.white : Colors.grey.shade700,
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),

                  // Chevron
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 9,
                    color: hasRides
                        ? primaryColor.withValues(alpha: 0.8)
                        : Colors.grey.shade400,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
