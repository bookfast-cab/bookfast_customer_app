import 'package:bookfast_customer/controllers/wallet_screen_controller.dart';
import 'package:bookfast_customer/models/wallet_model.dart';
import 'package:bookfast_customer/ui/screens/app_drawer.dart';
import 'package:bookfast_customer/ui/screens/refer_and_earn_screen.dart';
import 'package:bookfast_customer/ui/widgets/app_base_screen.dart';
import 'package:bookfast_customer/ui/widgets/app_text_widget.dart';
import 'package:bookfast_customer/ui/widgets/common_app_bar.dart';
import 'package:bookfast_customer/utils/app_colors.dart';
import 'package:bookfast_customer/utils/app_images.dart';
import 'package:bookfast_customer/utils/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late final WalletScreenController _controller;

  @override
  void initState() {
    super.initState();
    _controller = Get.put(WalletScreenController());
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.bfprimarythemeColor2,
      child: SafeArea(
        child: Scaffold(
          key: _scaffoldKey,
          drawer: const AppDrawer(),
          body: AppBaseScreen(
            child: Column(
              children: [
                CommonAppBar(
                  titleText: 'Wallet',
                  isTitleCenter: false,
                  titleTextColor: AppColors.textColor100,
                  leadingWidget: IconButton(
                    icon: Image.asset(AppImages.icDrawer, height: 32, width: 32),
                    onPressed: () {
                      _scaffoldKey.currentState?.openDrawer();
                    },
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.refresh_rounded, color: AppColors.textColor80),
                    tooltip: 'Refresh',
                    onPressed: () => _controller.fetchWalletData(showLoader: true),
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

                    return RefreshIndicator(
                      color: AppColors.bfprimarythemeColor2,
                      onRefresh: () => _controller.fetchWalletData(showLoader: false),
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 1. Balance Card
                            _buildBalanceCard(),

                            const SizedBox(height: 16),

                            // 2. Info Banner on how referral rewards work
                            _buildReferralInfoBanner(),

                            const SizedBox(height: 24),

                            // 3. Transactions Section Header
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 4,
                                      height: 18,
                                      decoration: BoxDecoration(
                                        color: AppColors.bfprimarythemeColor2,
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    AppTextWidget(
                                      'Recent Transactions',
                                      style: AppTextStyles.headingH5TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                        textColor: AppColors.textColor100,
                                      ),
                                    ),
                                  ],
                                ),
                                if (_controller.transactions.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppColors.bfprimarythemeColor2.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: AppTextWidget(
                                      '${_controller.transactions.length} records',
                                      style: AppTextStyles.body2RegularTextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        textColor: AppColors.bfprimarythemeColor2,
                                      ),
                                    ),
                                  ),
                              ],
                            ),

                            const SizedBox(height: 14),

                            // 4. Transactions List or Empty State
                            if (_controller.transactions.isEmpty)
                              _buildEmptyTransactions()
                            else
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: _controller.transactions.length,
                                separatorBuilder: (_, __) => const SizedBox(height: 10),
                                itemBuilder: (context, index) {
                                  final tx = _controller.transactions[index];
                                  return _buildTransactionCard(tx);
                                },
                              ),

                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBalanceCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.bfprimarythemeColor2,
            AppColors.bfprimarythemeColor2.withValues(alpha: 0.88),
            const Color(0xFFE65100),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.bfprimarythemeColor2.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 8),
                  AppTextWidget(
                    'TOTAL WALLET BALANCE',
                    style: AppTextStyles.body2RegularTextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      textColor: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.shield_outlined, color: Colors.white, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      '100% Safe',
                      style: AppTextStyles.body2RegularTextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        textColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '₹',
                style: AppTextStyles.headingH4TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  textColor: Colors.white,
                ),
              ),
              const SizedBox(width: 4),
              Obx(() => Text(
                    _controller.walletBalance.value.toStringAsFixed(2),
                    style: AppTextStyles.headingH4TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      textColor: Colors.white,
                    ),
                  )),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => Get.to(() => const ReferAndEarnScreen()),
                  icon: const Icon(Icons.card_giftcard_rounded, color: AppColors.bfprimarythemeColor2, size: 20),
                  label: const Text(
                    'Refer Friends & Earn',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.bfprimarythemeColor2,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReferralInfoBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.bfprimarythemeColor2.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: AppColors.bfprimarythemeColor2.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.info_outline_rounded,
              color: AppColors.bfprimarythemeColor2,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Referral Rewards in Wallet',
                  style: AppTextStyles.body2RegularTextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    textColor: AppColors.textColor90,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Share your referral code with friends. When they complete their first ride on BookFast, your reward is instantly credited to your wallet!',
                  style: AppTextStyles.body2RegularTextStyle(
                    fontSize: 11,
                    textColor: AppColors.textColor60,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionCard(WalletTransaction tx) {
    final isCredit = tx.isCredit;
    final color = isCredit ? Colors.green.shade700 : Colors.red.shade700;
    final bgColor = isCredit ? Colors.green.shade50 : Colors.red.shade50;
    final icon = isCredit ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded;

    String dateStr = '-';
    if (tx.dateTime != null) {
      dateStr = DateFormat('dd MMM yyyy, hh:mm a').format(tx.dateTime!);
    } else if (tx.createdAt != null) {
      dateStr = tx.createdAt!;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.textColor30.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: bgColor,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.message.isNotEmpty ? tx.message : (isCredit ? 'Money Credited' : 'Money Debited'),
                  style: AppTextStyles.body2RegularTextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    textColor: AppColors.textColor90,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      dateStr,
                      style: AppTextStyles.body2RegularTextStyle(
                        fontSize: 11,
                        textColor: AppColors.textColor40,
                      ),
                    ),
                    if (tx.orderId != null && tx.orderId!.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Text(
                        '• ${tx.orderId!.substring(0, tx.orderId!.length > 12 ? 12 : tx.orderId!.length)}',
                        style: AppTextStyles.body2RegularTextStyle(
                          fontSize: 10,
                          textColor: AppColors.textColor40,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '${isCredit ? '+' : '-'}₹${tx.amount.toStringAsFixed(0)}',
            style: AppTextStyles.body2RegularTextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              textColor: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyTransactions() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.textColor30.withValues(alpha: 0.4)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.bfprimarythemeColor2.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.card_giftcard_rounded,
              size: 40,
              color: AppColors.bfprimarythemeColor2,
            ),
          ),
          const SizedBox(height: 14),
          AppTextWidget(
            'No Wallet Transactions Yet',
            style: AppTextStyles.headingH5TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              textColor: AppColors.textColor80,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Invite your friends to BookFast! Once they complete their first ride, your referral bonus will be credited here automatically.',
            textAlign: TextAlign.center,
            style: AppTextStyles.body2RegularTextStyle(
              fontSize: 12,
              textColor: AppColors.textColor40,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => Get.to(() => const ReferAndEarnScreen()),
            icon: const Icon(Icons.share_outlined, size: 16, color: Colors.white),
            label: const Text(
              'Invite Friends Now',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.bfprimarythemeColor2,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
