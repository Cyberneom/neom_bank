import 'package:flutter/material.dart';
import 'package:neom_commons/ui/theme/app_color.dart';
import 'package:neom_commons/utils/constants/app_assets.dart';
import 'package:neom_commons/utils/datetime_utilities.dart';
import 'package:neom_core/app_config.dart';
import 'package:neom_core/domain/model/app_transaction.dart';
import 'package:neom_core/utils/constants/app_payment_constants.dart';
import 'package:neom_core/utils/enums/app_currency.dart';
import 'package:neom_core/utils/enums/app_in_use.dart';
import 'package:neom_core/utils/enums/transaction_type.dart';
import 'package:sint/sint.dart';

import 'transaction_detail_sheet.dart';

class TransactionTile extends StatelessWidget {
  final AppTransaction transaction;
  final String walletId;

  const TransactionTile({
    super.key,
    required this.transaction,
    required this.walletId,
  });

  bool _isCredit() {
    final w = walletId.trim().toLowerCase();
    final r = (transaction.recipientId ?? '').trim().toLowerCase();
    if (w.isNotEmpty && r.isNotEmpty) return r == w;
    return transaction.isPhysicalSale ||
        transaction.type == TransactionType.royaltyPayout ||
        transaction.type == TransactionType.deposit ||
        transaction.type == TransactionType.coupon ||
        transaction.type == TransactionType.loyaltyPoints ||
        transaction.type == TransactionType.refund;
  }

  @override
  Widget build(BuildContext context) {
    final meta = transaction.metadata;
    final isPhysical = transaction.isPhysicalSale;
    final isRoyalty =
        !isPhysical && transaction.type == TransactionType.royaltyPayout;
    final isCredit = _isCredit();
    final coinTicker = AppConfig.instance.appInUse == AppInUse.g ? 'GC' : 'EC';

    final bookTitle = (meta?['bookTitle'] ?? '').toString().trim();
    final rawQty = meta?['quantity'];
    final quantity =
        rawQty is num ? rawQty.toInt() : int.tryParse(rawQty?.toString() ?? '') ?? 0;
    final nodeName = (meta?['nodeName'] ?? '').toString().trim();
    final paymentMethod = TransactionDetailSheet.formatPaymentMethod(
      (meta?['paymentMethod'] ?? '').toString(),
    );
    final rawAuthorMxn = meta?['authorAmountMxn'];
    final authorAmountMxn = rawAuthorMxn is num
        ? rawAuthorMxn.toDouble()
        : double.tryParse(rawAuthorMxn?.toString() ?? '') ?? 0.0;
    final mxnSubtitle = authorAmountMxn > 0
        ? authorAmountMxn
        : (transaction.currency == AppCurrency.appCoin
            ? transaction.amount * AppPaymentConstants.appCoinToMxn
            : 0.0);

    final String titleText;
    if (isPhysical && bookTitle.isNotEmpty) {
      titleText = quantity > 1 ? '$bookTitle (x$quantity)' : bookTitle;
    } else if (transaction.description.isNotEmpty) {
      titleText = transaction.description;
    } else {
      titleText = transaction.type.name.tr.capitalize;
    }

    final dateStr = transaction.createdTime > 0
        ? DateTimeUtilities.dateFormat(transaction.createdTime)
        : '';
    final subtitleParts = <String>[
      if (isPhysical && nodeName.isNotEmpty) nodeName,
      if (isPhysical && paymentMethod.isNotEmpty) paymentMethod,
      if (dateStr.isNotEmpty) dateStr,
    ];

    final amountStr = TransactionDetailSheet.formatCoins(transaction.amount);
    final currencySuffix = transaction.currency == AppCurrency.appCoin
        ? coinTicker
        : transaction.currency.name.tr.toUpperCase();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: Material(
        color: isPhysical
            ? const Color(0xFF10B981).withValues(alpha: 0.08)
            : Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => showTransactionDetailSheet(
            context,
            transaction: transaction,
            walletId: walletId,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isPhysical
                    ? const Color(0xFF10B981).withValues(alpha: 0.32)
                    : Colors.white.withValues(alpha: 0.08),
              ),
            ),
            child: Row(
              children: [
                _buildLeading(isPhysical: isPhysical, isRoyalty: isRoyalty),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isPhysical)
                        Container(
                          margin: const EdgeInsets.only(bottom: 3),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Venta física POS',
                            style: TextStyle(
                              color: Color(0xFF6EE7B7),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      Text(
                        titleText,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: Colors.white,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (subtitleParts.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          subtitleParts.join(' · '),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white60,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${isCredit ? '+' : '-'} $amountStr $currencySuffix',
                      style: TextStyle(
                        color: isCredit
                            ? const Color(0xFF4ADE80)
                            : AppColor.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (mxnSubtitle > 0) ...[
                      const SizedBox(height: 2),
                      Text(
                        '\$${mxnSubtitle.toStringAsFixed(2)} MXN',
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.white38,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLeading({required bool isPhysical, required bool isRoyalty}) {
    if (isPhysical) {
      return Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: const Color(0xFF10B981).withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFF10B981).withValues(alpha: 0.45),
          ),
        ),
        child: const Icon(
          Icons.menu_book_rounded,
          color: Color(0xFF34D399),
          size: 22,
        ),
      );
    }
    if (isRoyalty) {
      return Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: const Color(0xFFF59E0B).withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFFF59E0B).withValues(alpha: 0.45),
          ),
        ),
        child: const Icon(
          Icons.auto_stories_rounded,
          color: Color(0xFFFBBF24),
          size: 22,
        ),
      );
    }
    return Image.asset(AppAssets.appCoin, height: 38);
  }
}

String getAmountToDisplay(AppTransaction transaction) {
  AppConfig.logger.t("Transaction amount: ${transaction.amount}");

  double amount = transaction.amount;

  if (amount.floor() == amount) {
    return amount.toInt().toString();
  } else {
    return amount.toStringAsFixed(1);
  }
}

String getCurrencyToDisplay(AppTransaction transaction) {
  AppCurrency currency = transaction.currency;
  return currency.name;
}
