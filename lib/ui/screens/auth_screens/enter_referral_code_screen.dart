import 'package:bookfast_customer/controllers/referral_conde_screen_controller.dart';
import 'package:bookfast_customer/ui/screens/home_map_view_screen.dart';
import 'package:bookfast_customer/ui/widgets/app_base_screen.dart';
import 'package:bookfast_customer/ui/widgets/common_app_bar.dart';
import 'package:bookfast_customer/utils/app_colors.dart';
import 'package:bookfast_customer/utils/app_images.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class EnterReferralCode extends StatefulWidget {
  const EnterReferralCode({super.key});

  @override
  State<EnterReferralCode> createState() => _EnterReferralCodeState();
}

class _EnterReferralCodeState extends State<EnterReferralCode> {
  late final ReferralCodeController _controller;

  @override
  void initState() {
    super.initState();
    _controller = Get.put(ReferralCodeController());
  }

  void _navigateToHome() {
    Get.offAll(() => const HomeMapViewScreen());
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.bfbackgroundColor,
      child: SafeArea(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: AppBaseScreen(
            child: Column(
              children: [
                CommonAppBar(
                  backButtonImage: AppImages.icBackWithPadding,
                  titleText: '',
                  backgroundColor: Colors.transparent,
                  onBackPress: () {
                    Get.back();
                  },
                  trailing: const Text(
                    'Skip',
                    style: TextStyle(
                      color: AppColors.bfprimarythemeColor2,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onTrailingPress: _navigateToHome,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 20),
                    child: Obx(() {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header Icon
                          Center(
                            child: Container(
                              height: 90,
                              width: 90,
                              decoration: BoxDecoration(
                                color: AppColors.bfCardLightBlue,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.bfprimarythemeColor2
                                        .withOpacity(0.12),
                                    blurRadius: 18,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.card_giftcard_rounded,
                                color: AppColors.bfprimarythemeColor2,
                                size: 44,
                              ),
                            ),
                          ),
                          const SizedBox(height: 30),

                          // Heading
                          const Text(
                            "Have a Referral Code?",
                            style: TextStyle(
                              color: Colors.black87,
                              fontWeight: FontWeight.bold,
                              fontSize: 24,
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Subheading
                          Text(
                            "Enter the referral code shared by your friend to get exclusive welcome benefits and discounts on your rides.",
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 14,
                              height: 1.45,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 36),

                          // Modern Referral Code Input
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.04),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: TextFormField(
                              controller:
                                  _controller.referralCodeController.value,
                              textCapitalization: TextCapitalization.characters,
                              textInputAction: TextInputAction.done,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 2,
                                color: Colors.black87,
                              ),
                              decoration: InputDecoration(
                                hintText: 'e.g. BF9821X',
                                hintStyle: TextStyle(
                                  color: Colors.grey.shade400,
                                  fontWeight: FontWeight.w400,
                                  letterSpacing: 1,
                                ),
                                prefixIcon: const Icon(
                                  Icons.confirmation_number_outlined,
                                  color: AppColors.bfprimarythemeColor2,
                                  size: 22,
                                ),
                                suffixIcon: InkWell(
                                  onTap: () async {
                                    ClipboardData? data =
                                        await Clipboard.getData(
                                            Clipboard.kTextPlain);
                                    if (data?.text != null &&
                                        data!.text!.trim().isNotEmpty) {
                                      _controller.referralCodeController
                                          .value.text = data.text!.trim();
                                    }
                                  },
                                  borderRadius: BorderRadius.circular(8),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 12),
                                    child: Text(
                                      'PASTE',
                                      style: TextStyle(
                                        color: AppColors.bfprimarythemeColor2,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                  ),
                                ),
                                filled: true,
                                fillColor: Colors.white,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 20, vertical: 18),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide(
                                      color: Colors.grey.shade300),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide(
                                      color: Colors.grey.shade200),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(
                                    color: AppColors.bfprimarythemeColor2,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                              cursorColor: AppColors.bfprimarythemeColor2,
                            ),
                          ),
                          const SizedBox(height: 12),

                          Text(
                            "Referral code is optional. You can skip if you don't have one.",
                            style: TextStyle(
                              color: Colors.grey.shade500,
                              fontSize: 12.5,
                            ),
                          ),
                          const SizedBox(height: 40),

                          // Submit Button
                          InkWell(
                            onTap: _controller.isLoading.value
                                ? null
                                : () {
                                    FocusScope.of(context).unfocus();
                                    if (_controller.referralCodeController
                                        .value.text.trim().isEmpty) {
                                      _navigateToHome();
                                    } else {
                                      _controller.hitReferralCodeApi(
                                        callBack: () {
                                          _navigateToHome();
                                        },
                                      );
                                    }
                                  },
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              height: 52,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: AppColors.bfprimarythemeColor2,
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.bfprimarythemeColor2
                                        .withOpacity(0.3),
                                    blurRadius: 12,
                                    offset: const Offset(0, 5),
                                  ),
                                ],
                              ),
                              child: _controller.isLoading.value
                                  ? const SizedBox(
                                      height: 22,
                                      width: 22,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2.2,
                                      ),
                                    )
                                  : const Text(
                                      'Apply & Continue',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Skip Button
                          Center(
                            child: TextButton(
                              onPressed: _navigateToHome,
                              child: Text(
                                "I don't have a code, Skip",
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
