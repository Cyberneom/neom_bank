import 'dart:math';

import 'package:flutter/material.dart';
import 'package:neom_commons/ui/theme/app_color.dart';
import 'package:neom_commons/ui/theme/app_theme.dart';
import 'package:neom_commons/utils/constants/app_assets.dart';
import 'package:neom_commons/utils/constants/app_page_id_constants.dart';
import 'package:neom_commons/utils/constants/translations/app_translation_constants.dart';
import 'package:neom_core/utils/constants/app_payment_constants.dart';
import 'package:sint/sint.dart'; // For SintBuilder

import '../wallet_controller.dart'; // Your WalletController
import 'bank_widgets.dart';

class WalletCard extends StatelessWidget {
  const WalletCard({
    super.key,
    this.maxWidth,
  });

  /// Optional cap for card sizing on wide (web/desktop) screens.
  /// When null, falls back to the device width (mobile behaviour).
  final double? maxWidth;

  @override
  Widget build(BuildContext context) {
    final referenceWidth = maxWidth ?? MediaQuery.of(context).size.width;
    final cardHeight = (referenceWidth / 2).clamp(180.0, 320.0);
    final iconSize = (referenceWidth / 7.5).clamp(48.0, 96.0);
    return SintBuilder<WalletController>(
      id: AppPageIdConstants.walletHistory, // Ensure this ID matches if you update from controller
      builder: (controller) => Container(
        constraints: BoxConstraints(minHeight: cardHeight),
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.all(Radius.circular(20.0)), // Slightly less rounded
          gradient: LinearGradient(
            colors: [
              AppColor.getMain().withValues(alpha: 0.95), // Slightly more opaque main color
              AppColor.surfaceElevated, // Your existing secondary gradient color
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            transform: const GradientRotation(pi / 5), // Adjusted rotation slightly
          ),
          boxShadow: [
            BoxShadow(
              color: AppColor.getMain().withValues(alpha: 0.3), // Shadow based on main color
              blurRadius: 15, // Softer blur
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1), // A darker, more subtle shadow
              blurRadius: 25,
              offset: const Offset(0, 12),
            ),
          ],
          border: Border.all( // Adding a subtle border
            color: Colors.white.withValues(alpha: 0.15),
            width: 0.5,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween, // Distribute space
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Flexible(
                    child: Text(
                      AppTranslationConstants.appCoin.tr.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white.withValues(alpha: 0.9),
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.5, // Increased letter spacing
                      ),
                    ),
                  ),
                  Icon(
                    Icons.wallet_rounded, // Material chip icon
                    color: Colors.white.withValues(alpha: 0.7),
                    size: 30,
                  ),
                  if(controller.sellAppCoins) IconButton(
                    iconSize: 30,
                    icon: CircleAvatar(
                      radius: 15,
                      backgroundColor: Colors.white.withValues(alpha: 0.7),
                      child: const Icon(
                        Icons.add,
                        color: Colors.black38,
                        size: 30,
                      ),
                    ),
                    onPressed: () {
                      showGetAppCoinsAlert(context, controller);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: iconSize,
                      height: iconSize,
                      child: ClipRRect(
                        borderRadius: const BorderRadius.all(Radius.circular(12.0)),
                        child: Image.asset(AppAssets.appCoin, fit: BoxFit.contain),
                      ),
                    ),
                    AppTheme.heightSpace10, // Increased space
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _formatBalance(controller.wallet?.balance ?? 0),
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 40, // Prominent balance
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '≈ \$${((controller.wallet?.balance.isFinite ?? false ? controller.wallet!.balance : 0.0) * AppPaymentConstants.appCoinToMxn).toStringAsFixed(2)} MXN',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.78),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              /// Bottom Row: Dummy Card Number
              // Text(
              //   "**** **** **** ${controller.wallet.id.isNotEmpty ? controller.wallet.id.substring(controller.wallet.id.length - min(4,controller.wallet.id.length)) : '****'}", // Display last 4 digits of wallet ID or a placeholder
              //   style: TextStyle(
              //     fontSize: 15,
              //     color: Colors.white.withValues(alpha: 0.75),
              //     letterSpacing: 2.5, // Wider spacing for card number feel
              //     fontFamily: 'monospace', // Monospace font for card numbers
              //   ),
              // ),
            ],
          ),
        ),
      ),
    );
  }

  static String _formatBalance(double raw) {
    final safe = raw.isFinite && raw >= 0 ? raw : 0.0;
    final intPart = safe.truncate().toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]},',
        );
    final fractional = safe - safe.truncate();
    if (fractional.abs() < 0.005) return intPart;
    final decimals = safe.toStringAsFixed(2).split('.').last;
    return '$intPart.$decimals';
  }
}
