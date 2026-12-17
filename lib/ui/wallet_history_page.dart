import 'package:flutter/material.dart';
import 'package:neom_commons/app_flavour.dart';
import 'package:neom_commons/ui/theme/app_color.dart';
import 'package:neom_commons/ui/theme/app_theme.dart';
import 'package:neom_commons/utils/constants/app_page_id_constants.dart';
import 'package:neom_commons/utils/constants/translations/app_translation_constants.dart';
import 'package:neom_core/app_config.dart';
import 'package:neom_core/domain/model/app_transaction.dart';
import 'package:neom_core/utils/constants/app_route_constants.dart';
import 'package:neom_core/utils/enums/app_in_use.dart';
import 'package:neom_core/utils/enums/wallet_status.dart';
import 'package:sint/sint.dart';

import '../utils/constants/bank_translation_constants.dart';
import '../utils/constants/tip_translation_constants.dart';
import 'wallet_controller.dart';
import 'widgets/transaction_detail_sheet.dart';
import 'widgets/transaction_tile.dart';
import 'widgets/wallet_card.dart';
import 'widgets/wallet_widgets.dart';

class WalletHistoryPage extends StatelessWidget {
  const WalletHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth > 720;
    final contentMaxWidth = isWide ? 600.0 : screenWidth;
    return SintBuilder<WalletController>(
      id: AppPageIdConstants.walletHistory,
      init: WalletController(),
      builder: (controller) => Scaffold(
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: SintAppBar(title: AppTranslationConstants.wallet.tr),
        ),
        backgroundColor: AppFlavour.getBackgroundColor(),
        body: Stack(
          children: [
            Container(
              decoration: AppTheme.appBoxDecoration,
              height: AppTheme.fullHeight(context),
              child: controller.isLoading.value
                  ? const Center(child: CircularProgressIndicator())
                  : Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: contentMaxWidth),
                        child: RefreshIndicator(
                          onRefresh: () => controller.loadWalletInfo(),
                          child: ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.only(bottom: 32),
                            children: [
                              AppTheme.heightSpace20,
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 28),
                                child: WalletCard(
                                  maxWidth: contentMaxWidth - 56,
                                ),
                              ),
                              if (controller.sellAppCoins) ...[
                                AppTheme.heightSpace10,
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 28,
                                  ),
                                  child: SizedBox(
                                    width: double.infinity,
                                    height: 46,
                                    child: ElevatedButton.icon(
                                      onPressed: () =>
                                          controller.buyGigCoinPack(context),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.amber,
                                        foregroundColor: Colors.black,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.shopping_cart_checkout_rounded,
                                        size: 19,
                                      ),
                                      label: Text(
                                        TipTranslationConstants
                                            .tipBuyStarterPack.tr,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14.5,
                                          color: Colors.black,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                              if (controller.hasCreatorIncome ||
                                  AppConfig.instance.appInUse ==
                                      AppInUse.e) ...[
                                const SizedBox(height: 16),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  child: _CreatorIncomeSummaryCard(
                                    controller: controller,
                                  ),
                                ),
                              ],
                              AppTheme.heightSpace20,
                              Divider(thickness: 1, color: AppColor.white80),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      BankTranslationConstants
                                          .transactionsHistory.tr,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 18.0,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Toca cualquier movimiento para ver el detalle completo',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color:
                                            Colors.white.withValues(alpha: 0.55),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              if (controller.transactions.isNotEmpty)
                                _buildFilterChips(controller),
                              const SizedBox(height: 6),
                              if (controller.transactions.isEmpty)
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 28),
                                  child: buildNoHistoryToShow(
                                    context,
                                    controller,
                                  ),
                                )
                              else if (controller.filteredTransactions.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 36,
                                  ),
                                  child: Column(
                                    children: [
                                      const Icon(
                                        Icons.receipt_long_outlined,
                                        color: Colors.white38,
                                        size: 42,
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        controller.activeFilter ==
                                                WalletTransactionFilter
                                                    .physicalSales
                                            ? 'Aún no tienes ventas físicas registradas en tu Wallet.'
                                            : 'No hay movimientos en esta categoría.',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: Colors.white60,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                ...controller.filteredTransactions.map(
                                  (AppTransaction tx) => TransactionTile(
                                    transaction: tx,
                                    walletId: controller.wallet?.id ?? '',
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
            if (!controller.isLoading.value &&
                controller.wallet?.status != WalletStatus.active)
              Positioned.fill(
                child: AbsorbPointer(
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.9),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppTheme.padding20),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              color: AppColor.white,
                              size: 60,
                            ),
                            AppTheme.heightSpace20,
                            Text(
                              BankTranslationConstants.walletNotActive.tr,
                              style: const TextStyle(
                                fontSize: 22.0,
                                fontWeight: FontWeight.bold,
                                color: AppColor.white,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            AppTheme.heightSpace10,
                            Text(
                              BankTranslationConstants
                                  .contactSupportForActivation.tr,
                              style: const TextStyle(
                                fontSize: 16.0,
                                color: Colors.white70,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChips(WalletController controller) {
    final items = <(WalletTransactionFilter, String, int)>[
      (WalletTransactionFilter.all, 'Todos', controller.transactions.length),
      (
        WalletTransactionFilter.physicalSales,
        'Ventas físicas',
        controller.physicalSalesCount,
      ),
      (
        WalletTransactionFilter.royalties,
        'Regalías',
        controller.royaltyTransactions.length,
      ),
      (
        WalletTransactionFilter.other,
        'Otros',
        controller.otherTransactions.length,
      ),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: items.map((entry) {
          final filter = entry.$1;
          final label = entry.$2;
          final count = entry.$3;
          final selected = controller.activeFilter == filter;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text('$label ($count)'),
              selected: selected,
              onSelected: (_) => controller.setFilter(filter),
              selectedColor: filter == WalletTransactionFilter.physicalSales
                  ? const Color(0xFF10B981).withValues(alpha: 0.28)
                  : AppColor.getMain().withValues(alpha: 0.35),
              backgroundColor: Colors.white.withValues(alpha: 0.06),
              side: BorderSide(
                color: selected
                    ? (filter == WalletTransactionFilter.physicalSales
                        ? const Color(0xFF34D399)
                        : AppColor.getMain())
                    : Colors.white24,
              ),
              labelStyle: TextStyle(
                color: selected ? Colors.white : Colors.white70,
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _CreatorIncomeSummaryCard extends StatelessWidget {
  final WalletController controller;

  const _CreatorIncomeSummaryCard({required this.controller});

  @override
  Widget build(BuildContext context) {
    final isEmxi = AppConfig.instance.appInUse == AppInUse.e;
    final ticker = controller.coinTicker;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.point_of_sale_rounded,
                color: Color(0xFF34D399),
                size: 18,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Ingresos y Ventas Físicas',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (isEmxi)
                TextButton.icon(
                  onPressed: () => Sint.toNamed(AppRouteConstants.nupaleHome),
                  style: TextButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(
                    Icons.bar_chart_rounded,
                    size: 15,
                    color: Color(0xFFFBBF24),
                  ),
                  label: const Text(
                    'Estadísticas NUPALE',
                    style: TextStyle(
                      color: Color(0xFFFBBF24),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _miniMetric(
                  label: 'Ventas físicas',
                  primary:
                      '\$${controller.physicalSalesMxn.toStringAsFixed(2)} MXN',
                  secondary:
                      '${controller.physicalCopiesSold} ejemp. · ${TransactionDetailSheet.formatCoins(controller.physicalSalesCoins)} $ticker',
                  accent: const Color(0xFF34D399),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _miniMetric(
                  label: 'Regalías digitales',
                  primary:
                      '${TransactionDetailSheet.formatCoins(controller.digitalRoyaltiesCoins)} $ticker',
                  secondary:
                      '\$${controller.digitalRoyaltiesMxn.toStringAsFixed(2)} MXN',
                  accent: const Color(0xFFFBBF24),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniMetric({
    required String label,
    required String primary,
    required String secondary,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: accent,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            primary,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            secondary,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white60,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
