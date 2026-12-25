import 'package:bookfast_customer/controllers/refer_and_earn_screen_controller.dart';
import 'package:bookfast_customer/models/referral_details_model.dart';
import 'package:bookfast_customer/ui/screens/app_drawer.dart';
import 'package:bookfast_customer/ui/widgets/app_base_screen.dart';
import 'package:bookfast_customer/ui/widgets/common_app_bar.dart';
import 'package:bookfast_customer/utils/app_colors.dart';
import 'package:bookfast_customer/utils/app_images.dart';
import 'package:bookfast_customer/utils/app_strings.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ReferAndEarnScreen extends StatefulWidget {
  final bool isFromDrawer;
  const ReferAndEarnScreen({super.key, this.isFromDrawer = true});

  @override
  State<ReferAndEarnScreen> createState() => _ReferAndEarnScreenState();
}

class _ReferAndEarnScreenState extends State<ReferAndEarnScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final ReferAndFriendScreenController _controller =
      Get.put(ReferAndFriendScreenController());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.fetchReferralDetails(showLoader: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.bfbackgroundColor,
      child: SafeArea(
        child: Scaffold(
          key: _scaffoldKey,
          backgroundColor: Colors.transparent,
          drawer: widget.isFromDrawer ? const AppDrawer() : null,
          body: AppBaseScreen(
            child: Column(
              children: [
                CommonAppBar(
                  titleText: AppStrings.strReferAndEarn,
                  isTitleCenter: false,
                  titleTextColor: Colors.black87,
                  backgroundColor: Colors.transparent,
                  leadingWidget: widget.isFromDrawer
                      ? IconButton(
                          icon: Image.asset(AppImages.icDrawer,
                              height: 28, width: 28),
                          onPressed: () {
                            _scaffoldKey.currentState?.openDrawer();
                          },
                        )
                      : IconButton(
                          icon: Image.asset(AppImages.icBackWithPadding,
                              height: 24, width: 24),
                          onPressed: () {
                            Get.back();
                          },
                        ),
                ),
                Expanded(
                  child: Obx(() {
                    if (_controller.isLoading.value) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.bfprimarythemeColor2,
                        ),
                      );
                    }

                    final hasContent = _controller.title.value.isNotEmpty ||
                        _controller.description.value.isNotEmpty ||
                        _controller.referralCode.value.isNotEmpty ||
                        _controller.howItWorks.isNotEmpty ||
                        _controller.referredUsers.isNotEmpty;

                    if (!hasContent) {
                      return RefreshIndicator(
                        color: AppColors.bfprimarythemeColor2,
                        onRefresh: () async {
                          await _controller.fetchReferralDetails(
                              showLoader: true);
                        },
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics(),
                          ),
                          child: Container(
                            height: MediaQuery.of(context).size.height * 0.7,
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(18),
                                  decoration: const BoxDecoration(
                                    color: AppColors.bfCardLightBlue,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.card_giftcard_rounded,
                                    size: 48,
                                    color: AppColors.bfprimarythemeColor2,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                const Text(
                                  "No Referral Data",
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  "Referral details could not be loaded from server. Please pull to refresh.",
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey.shade600,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                OutlinedButton.icon(
                                  onPressed: () {
                                    _controller.fetchReferralDetails(
                                        showLoader: true);
                                  },
                                  icon: const Icon(Icons.refresh_rounded,
                                      size: 18),
                                  label: const Text("Refresh"),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor:
                                        AppColors.bfprimarythemeColor2,
                                    side: const BorderSide(
                                        color: AppColors.bfprimarythemeColor2),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }

                    return RefreshIndicator(
                      color: AppColors.bfprimarythemeColor2,
                      onRefresh: () async {
                        await _controller.fetchReferralDetails(
                            showLoader: false);
                      },
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // 1. Hero / Refer Friend Promotional Banner (Strictly from API)
                            if (_controller.title.value.isNotEmpty ||
                                _controller.description.value.isNotEmpty) ...[
                              _buildHeroBanner(),
                              const SizedBox(height: 20),
                            ],

                            // 2. Referral Code Card (Strictly from API)
                            if (_controller
                                .referralCode.value.isNotEmpty) ...[
                              _buildReferralCodeCard(),
                              const SizedBox(height: 20),
                            ],

                            // 3. Quick Action Buttons (Share / Copy Link - Strictly from API)
                            if (_controller.getActiveShareUrl().isNotEmpty ||
                                _controller
                                    .referralCode.value.isNotEmpty) ...[
                              _buildQuickActions(context),
                              const SizedBox(height: 24),
                            ],

                            // 4. How It Works Section (Strictly from API)
                            if (_controller.howItWorks.isNotEmpty ||
                                _controller
                                    .howItWorksRaw.value.isNotEmpty) ...[
                              _buildHowItWorks(),
                              const SizedBox(height: 24),
                            ],

                            // 5. My Referrals Listing with Status (Strictly from API)
                            _buildMyReferralsSection(),

                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
                Obx(() {
                  final canShare = _controller.getActiveShareUrl().isNotEmpty ||
                      _controller.shareMessage.value.isNotEmpty ||
                      _controller.referralCode.value.isNotEmpty;
                  if (!canShare) return const SizedBox.shrink();
                  return _buildBottomShareButton(context);
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // 1. Hero Promotional Banner (Strictly from API)
  Widget _buildHeroBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppColors.bfprimarythemeColor2,
            Color(0xFF0D47A1),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.bfprimarythemeColor2.withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.card_giftcard_rounded,
              color: Colors.white,
              size: 40,
            ),
          ),
          if (_controller.title.value.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              _controller.title.value,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.3,
              ),
            ),
          ],
          if (_controller.description.value.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              _controller.description.value,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withOpacity(0.9),
                fontSize: 14,
                height: 1.4,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
          if (_controller.rewardAmount.value.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.amber.shade400,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                "Earn ₹${_controller.rewardAmount.value} Wallet Balance",
                style: const TextStyle(
                  color: Colors.black87,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // 2. Referral Code Card (Strictly from API)
  Widget _buildReferralCodeCard() {
    final code = _controller.referralCode.value;
    if (code.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            "YOUR UNIQUE REFERRAL CODE",
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Colors.grey.shade600,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 14),
          DottedBorder(
            borderType: BorderType.RRect,
            radius: const Radius.circular(14),
            dashPattern: const [8, 5],
            color: AppColors.bfprimarythemeColor2.withOpacity(0.7),
            strokeWidth: 1.8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.bfCardLightBlue,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      code,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 3,
                        color: AppColors.bfprimarythemeColor2,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      _controller.copyReferralCode();
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.bfprimarythemeColor2,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.copy_rounded,
                              size: 16, color: Colors.white),
                          SizedBox(width: 6),
                          Text(
                            "COPY",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            "Tap to copy and share directly with your contacts",
            style: TextStyle(
              color: Colors.grey.shade500,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // 3. Quick Actions
  Widget _buildQuickActions(BuildContext context) {
    final hasCode = _controller.referralCode.value.isNotEmpty;
    final hasUrl = _controller.getActiveShareUrl().isNotEmpty;

    return Row(
      children: [
        if (hasCode)
          Expanded(
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: () {
                  _controller.shareReferral(context: context);
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.grey.shade200,
                      width: 1.2,
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.share_outlined,
                          size: 20, color: AppColors.bfprimarythemeColor2),
                      SizedBox(width: 8),
                      Text(
                        "Share Code",
                        style: TextStyle(
                          color: Colors.black87,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (hasCode && hasUrl) const SizedBox(width: 14),
        if (hasUrl)
          Expanded(
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: () {
                  _controller.copyShareUrl();
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.grey.shade200,
                      width: 1.2,
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.link_rounded,
                          size: 20, color: AppColors.bfprimarythemeColor2),
                      SizedBox(width: 8),
                      Text(
                        "Copy Link",
                        style: TextStyle(
                          color: Colors.black87,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  // 4. How It Works Section (Strictly from API)
  Widget _buildHowItWorks() {
    final steps = _controller.howItWorks;
    final rawText = _controller.howItWorksRaw.value;

    if (steps.isEmpty && rawText.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.lightbulb_outline_rounded,
                  color: AppColors.bfprimarythemeColor2, size: 22),
              SizedBox(width: 10),
              Text(
                "How It Works",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (steps.isNotEmpty) ...[
            for (int i = 0; i < steps.length; i++) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: AppColors.bfCardLightBlue,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      "${i + 1}",
                      style: const TextStyle(
                        color: AppColors.bfprimarythemeColor2,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      steps[i],
                      style: TextStyle(
                        fontSize: 13.5,
                        color: Colors.grey.shade700,
                        height: 1.45,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              if (i < steps.length - 1)
                Padding(
                  padding: const EdgeInsets.only(left: 13, top: 4, bottom: 4),
                  child: Container(
                    height: 18,
                    width: 2,
                    color: Colors.grey.shade200,
                  ),
                ),
            ],
          ] else if (rawText.isNotEmpty) ...[
            Text(
              rawText,
              style: TextStyle(
                fontSize: 13.5,
                color: Colors.grey.shade700,
                height: 1.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // 5. My Referrals Section (Strictly from API)
  Widget _buildMyReferralsSection() {
    final referrals = _controller.referredUsers;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: AppColors.bfCardLightBlue,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.people_outline_rounded,
                  color: AppColors.bfprimarythemeColor2,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  "My Referrals",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ),
              if (referrals.isNotEmpty)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.bfCardLightBlue,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    "${referrals.length} Joined",
                    style: const TextStyle(
                      color: AppColors.bfprimarythemeColor2,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),

          // Total Earned Banner (if provided by API)
          if (_controller.totalEarned.value.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFC8E6C9)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.account_balance_wallet_outlined,
                      color: Color(0xFF2E7D32), size: 18),
                  const SizedBox(width: 8),
                  Text(
                    "Total Balance Earned: ₹${_controller.totalEarned.value}",
                    style: const TextStyle(
                      color: Color(0xFF2E7D32),
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),

          // List or Empty State
          if (referrals.isNotEmpty) ...[
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: referrals.length,
              separatorBuilder: (context, index) =>
                  Divider(height: 20, color: Colors.grey.shade100),
              itemBuilder: (context, index) {
                final user = referrals[index];
                return _buildReferredUserTile(user);
              },
            ),
          ] else ...[
            _buildEmptyReferralsState(),
          ],
        ],
      ),
    );
  }

  // Individual Referred User Row
  Widget _buildReferredUserTile(ReferredUser user) {
    final name = (user.name != null && user.name!.trim().isNotEmpty)
        ? user.name!.trim()
        : "User";
    final initial = name.isNotEmpty ? name[0].toUpperCase() : "U";
    final phone = _maskPhoneNumber(user.phoneNumber ?? '');
    final date = _formatReferralDate(user.date);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: AppColors.bfCardLightBlue,
          child: Text(
            initial,
            style: const TextStyle(
              color: AppColors.bfprimarythemeColor2,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                phone.isNotEmpty
                    ? phone
                    : (date.isNotEmpty ? date : ""),
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade500,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (user.status != null && user.status!.isNotEmpty)
              _buildStatusBadge(user.status!),
            if (user.rewardAmount != null &&
                user.rewardAmount.toString().isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(
                "+₹${user.rewardAmount}",
                style: const TextStyle(
                  color: Color(0xFF2E7D32),
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  // Status Badge Helper
  Widget _buildStatusBadge(String status) {
    final lower = status.toLowerCase();
    Color bgColor;
    Color textColor;
    IconData icon;

    if (lower.contains('complete') ||
        lower.contains('credit') ||
        lower.contains('success') ||
        lower.contains('done')) {
      bgColor = const Color(0xFFE8F5E9);
      textColor = const Color(0xFF2E7D32);
      icon = Icons.check_circle_rounded;
    } else if (lower.contains('pend') ||
        lower.contains('wait') ||
        lower.contains('first ride')) {
      bgColor = const Color(0xFFFFF3E0);
      textColor = const Color(0xFFE65100);
      icon = Icons.schedule_rounded;
    } else if (lower.contains('cancel') || lower.contains('fail')) {
      bgColor = const Color(0xFFFFEBEE);
      textColor = const Color(0xFFC62828);
      icon = Icons.cancel_outlined;
    } else {
      bgColor = AppColors.bfCardLightBlue;
      textColor = AppColors.bfprimarythemeColor2;
      icon = Icons.person_outline;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: textColor),
          const SizedBox(width: 4),
          Text(
            status,
            style: TextStyle(
              color: textColor,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // Empty State for Referrals
  Widget _buildEmptyReferralsState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      alignment: Alignment.center,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: const BoxDecoration(
              color: AppColors.bfbackgroundColor,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.person_add_alt_1_outlined,
              size: 32,
              color: Colors.grey.shade400,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            "No Referrals Yet",
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "When friends join with your code, their status and rewards will appear here.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: Colors.grey.shade500,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  // Helper to mask phone number for privacy
  String _maskPhoneNumber(String phone) {
    final cleaned = phone.replaceAll(RegExp(r'\s+'), '');
    if (cleaned.length >= 10) {
      final start = cleaned.substring(0, 3);
      final end = cleaned.substring(cleaned.length - 3);
      return "$start****$end";
    }
    return phone;
  }

  // Helper to format date
  String _formatReferralDate(String? rawDate) {
    if (rawDate == null || rawDate.isEmpty) return '';
    try {
      final parsed = DateTime.tryParse(rawDate);
      if (parsed != null) {
        return "${parsed.day} ${_monthName(parsed.month)} ${parsed.year}";
      }
    } catch (_) {}
    return rawDate;
  }

  String _monthName(int month) {
    const months = [
      "Jan",
      "Feb",
      "Mar",
      "Apr",
      "May",
      "Jun",
      "Jul",
      "Aug",
      "Sep",
      "Oct",
      "Nov",
      "Dec"
    ];
    if (month >= 1 && month <= 12) return months[month - 1];
    return "";
  }

  // Bottom Sticky Share Button
  Widget _buildBottomShareButton(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: SafeArea(
        top: false,
        child: Material(
          color: AppColors.bfprimarythemeColor2,
          borderRadius: BorderRadius.circular(14),
          elevation: 3,
          shadowColor: AppColors.bfprimarythemeColor2.withOpacity(0.35),
          child: InkWell(
            onTap: () {
              _controller.shareReferral(context: context);
            },
            borderRadius: BorderRadius.circular(14),
            child: Container(
              height: 52,
              alignment: Alignment.center,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.share_rounded, color: Colors.white, size: 20),
                  SizedBox(width: 10),
                  Text(
                    "Refer Friends Now",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
