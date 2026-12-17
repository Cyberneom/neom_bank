import 'package:flutter/material.dart';
import 'package:neom_commons/ui/theme/app_color.dart';
import 'package:neom_commons/utils/datetime_utilities.dart';
import 'package:neom_core/app_config.dart';
import 'package:neom_core/domain/model/app_transaction.dart';
import 'package:neom_core/utils/constants/app_payment_constants.dart';
import 'package:neom_core/utils/enums/app_currency.dart';
import 'package:neom_core/utils/enums/app_in_use.dart';
import 'package:neom_core/utils/enums/transaction_status.dart';
import 'package:neom_core/utils/enums/transaction_type.dart';

/// Shows a rich modal bottom sheet with full details for a wallet transaction,
/// including all POS physical book sale fields (title, copies, sale point/fair,
/// unit price, discount, author share in MXN and platform coins, payment method,
/// buyer, receipt folio, and cashier notes).
Future<void> showTransactionDetailSheet(
  BuildContext context, {
  required AppTransaction transaction,
  required String walletId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => TransactionDetailSheet(
      transaction: transaction,
      walletId: walletId,
    ),
  );
}

class TransactionDetailSheet extends StatelessWidget {
  final AppTransaction transaction;
  final String walletId;

  const TransactionDetailSheet({
    super.key,
    required this.transaction,
    required this.walletId,
  });

  static String formatCoins(double value) {
    if (!value.isFinite) return '0';
    if (value.floorToDouble() == value) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(2);
  }

  static String formatPaymentMethod(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'efectivo':
        return 'Efectivo';
      case 'tarjeta':
      case 'stripe_card':
        return 'Tarjeta';
      case 'tarjeta_mp':
        return 'Tarjeta (Mercado Pago)';
      case 'transferencia':
        return 'Transferencia SPEI';
      case 'emxicoin':
      case 'emxi_coin':
      case 'appcoin':
        return 'EMXI Coins';
      case 'mixto':
        return 'Pago mixto';
      case 'otro':
        return 'Otro';
      default:
        return raw.trim();
    }
  }

  static String statusLabel(TransactionStatus status) {
    switch (status) {
      case TransactionStatus.completed:
        return 'Completada';
      case TransactionStatus.pending:
        return 'Pendiente';
      case TransactionStatus.processing:
        return 'Procesando';
      case TransactionStatus.onHold:
        return 'En revisión';
      case TransactionStatus.failed:
        return 'Fallida';
      case TransactionStatus.declined:
        return 'Rechazada';
      case TransactionStatus.cancelled:
        return 'Cancelada';
      case TransactionStatus.refunded:
      case TransactionStatus.rolledBack:
        return 'Reembolsada';
      case TransactionStatus.unknown:
        return 'Registrada';
    }
  }

  static Color statusColor(TransactionStatus status) {
    switch (status) {
      case TransactionStatus.completed:
        return const Color(0xFF4ADE80);
      case TransactionStatus.pending:
      case TransactionStatus.onHold:
        return const Color(0xFFFBBF24);
      case TransactionStatus.processing:
        return const Color(0xFF38BDF8);
      case TransactionStatus.failed:
      case TransactionStatus.declined:
      case TransactionStatus.cancelled:
        return const Color(0xFFF87171);
      case TransactionStatus.refunded:
      case TransactionStatus.rolledBack:
        return const Color(0xFF60A5FA);
      case TransactionStatus.unknown:
        return Colors.white54;
    }
  }

  static String typeLabel(AppTransaction tx) {
    if (tx.isPhysicalSale) return 'Venta física de libro';
    switch (tx.type) {
      case TransactionType.physicalSale:
        return 'Venta física de libro';
      case TransactionType.royaltyPayout:
        return 'Regalías digitales';
      case TransactionType.deposit:
        return 'Depósito';
      case TransactionType.coupon:
        return 'Cupón';
      case TransactionType.loyaltyPoints:
        return 'Puntos de lealtad';
      case TransactionType.refund:
        return 'Reembolso';
      case TransactionType.withdrawal:
        return 'Retiro / Liquidación';
      case TransactionType.purchase:
        return 'Compra';
      case TransactionType.transfer:
        return 'Transferencia';
      case TransactionType.tip:
        return 'Propina / Apoyo';
    }
  }

  static double _metaDouble(Map<String, dynamic>? meta, String key) {
    final v = meta?[key];
    if (v is num) return v.isFinite ? v.toDouble() : 0.0;
    return double.tryParse(v?.toString() ?? '') ?? 0.0;
  }

  static int _metaInt(Map<String, dynamic>? meta, String key) {
    final v = meta?[key];
    if (v is num) return v.isFinite ? v.toInt() : 0;
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }

  static String _metaStr(Map<String, dynamic>? meta, String key) =>
      (meta?[key] ?? '').toString().trim();

  @override
  Widget build(BuildContext context) {
    final meta = transaction.metadata;
    final isPhysical = transaction.isPhysicalSale;
    final isCredit = _isCredit(transaction, walletId);
    final isGigmeout = AppConfig.instance.appInUse == AppInUse.g;
    final coinLabel = isGigmeout ? 'GigCoins' : 'EMXI Coins';
    final coinTicker = isGigmeout ? 'GC' : 'EC';
    final coinRate = _metaDouble(meta, 'coinToMxn') > 0
        ? _metaDouble(meta, 'coinToMxn')
        : AppPaymentConstants.appCoinToMxn;

    final authorAmountMxn = _metaDouble(meta, 'authorAmountMxn');
    final mxnEquivalent = authorAmountMxn > 0
        ? authorAmountMxn
        : (transaction.currency == AppCurrency.appCoin
            ? transaction.amount * coinRate
            : transaction.amount);

    final bookTitle = _metaStr(meta, 'bookTitle');
    final authorName = _metaStr(meta, 'authorName');
    final quantity = _metaInt(meta, 'quantity');
    final totalCopiesSold = _metaInt(meta, 'totalCopiesSold');
    final nodeName = _metaStr(meta, 'nodeName');
    final unitPriceMxn = _metaDouble(meta, 'unitPriceMxn');
    final discountPercent = _metaDouble(meta, 'discountPercent');
    final finalAmountMxn = _metaDouble(meta, 'finalAmountMxn');
    final authorSharePct = _metaDouble(meta, 'authorSharePct');
    final paymentMethod = formatPaymentMethod(_metaStr(meta, 'paymentMethod'));
    final cardAuthCode = _metaStr(meta, 'cardAuthCode');
    final buyerName = _metaStr(meta, 'buyerName');
    final notes = _metaStr(meta, 'notes');
    final saleId = _metaStr(meta, 'saleId').isNotEmpty
        ? _metaStr(meta, 'saleId')
        : (transaction.orderId ?? '').trim();

    final accent = isPhysical
        ? const Color(0xFF10B981)
        : (transaction.type == TransactionType.royaltyPayout
            ? const Color(0xFFF59E0B)
            : (isCredit ? const Color(0xFF4ADE80) : const Color(0xFF60A5FA)));

    return DraggableScrollableSheet(
      initialChildSize: isPhysical ? 0.72 : 0.52,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) => Container(
        decoration: BoxDecoration(
          color: AppColor.surfaceElevated,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          border: Border(
            top: BorderSide(color: accent.withValues(alpha: 0.4), width: 1.5),
          ),
        ),
        child: ListView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: accent.withValues(alpha: 0.4)),
                  ),
                  child: Icon(
                    isPhysical
                        ? Icons.menu_book_rounded
                        : (transaction.type == TransactionType.royaltyPayout
                            ? Icons.auto_stories_rounded
                            : (isCredit
                                ? Icons.arrow_downward_rounded
                                : Icons.arrow_upward_rounded)),
                    color: accent,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        typeLabel(transaction),
                        style: TextStyle(
                          color: accent,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        bookTitle.isNotEmpty
                            ? bookTitle
                            : (transaction.description.isNotEmpty
                                ? transaction.description
                                : typeLabel(transaction)),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor(transaction.status)
                        .withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    statusLabel(transaction.status),
                    style: TextStyle(
                      color: statusColor(transaction.status),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            // Highlight amount card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isCredit ? 'Acreditado en tu Wallet' : 'Monto',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '${isCredit ? '+' : '-'} ${formatCoins(transaction.amount)} ${transaction.currency == AppCurrency.appCoin ? coinLabel : transaction.currency.name.toUpperCase()}',
                            maxLines: 1,
                            style: TextStyle(
                              color: isCredit
                                  ? const Color(0xFF4ADE80)
                                  : Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (mxnEquivalent > 0) ...[
                    const SizedBox(width: 12),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text(
                            'Equivalente MXN',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                TextStyle(color: Colors.white54, fontSize: 11),
                          ),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              '\$${mxnEquivalent.toStringAsFixed(2)} MXN',
                              maxLines: 1,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Divider(color: Colors.white12),
            const SizedBox(height: 8),

            // Detailed breakdown rows
            if (isPhysical) ...[
              if (bookTitle.isNotEmpty)
                _detailRow('Libro vendido', bookTitle),
              if (authorName.isNotEmpty)
                _detailRow('Autor', authorName),
              if (quantity > 0)
                _detailRow(
                  'Ejemplares vendidos',
                  totalCopiesSold > 0
                      ? '$quantity ($totalCopiesSold acumulados en total)'
                      : '$quantity',
                ),
              if (nodeName.isNotEmpty)
                _detailRow('Punto de venta', nodeName),
              if (unitPriceMxn > 0)
                _detailRow(
                  'Precio unitario',
                  '\$${unitPriceMxn.toStringAsFixed(2)} MXN',
                ),
              if (discountPercent > 0)
                _detailRow(
                  'Descuento aplicado',
                  '${discountPercent.toStringAsFixed(1)}%',
                ),
              if (finalAmountMxn > 0)
                _detailRow(
                  'Total cobrado en caja',
                  '\$${finalAmountMxn.toStringAsFixed(2)} MXN',
                ),
              if (authorSharePct > 0 || authorAmountMxn > 0)
                _detailRow(
                  'Tu participación',
                  [
                    if (authorSharePct > 0)
                      '${authorSharePct.toStringAsFixed(0)}%',
                    if (authorAmountMxn > 0)
                      '\$${authorAmountMxn.toStringAsFixed(2)} MXN',
                  ].join(' · '),
                  highlight: true,
                ),
              _detailRow(
                'Tipo de cambio',
                '1 $coinTicker = \$${coinRate.toStringAsFixed(2)} MXN',
              ),
              if (paymentMethod.isNotEmpty)
                _detailRow('Método de pago', paymentMethod),
              if (buyerName.isNotEmpty)
                _detailRow('Comprador', buyerName),
              if (cardAuthCode.isNotEmpty)
                _detailRow('Referencia / Auth', cardAuthCode),
              if (notes.isNotEmpty) _detailRow('Notas de caja', notes),
            ] else ...[
              if (transaction.description.isNotEmpty)
                _detailRow('Concepto', transaction.description),
              if (transaction.currency == AppCurrency.appCoin)
                _detailRow(
                  'Tipo de cambio',
                  '1 $coinTicker = \$${coinRate.toStringAsFixed(2)} MXN',
                ),
            ],

            if (transaction.createdTime > 0)
              _detailRow(
                'Fecha y hora',
                DateTimeUtilities.dateFormat(transaction.createdTime),
              ),
            if (saleId.isNotEmpty) _detailRow('Folio / Referencia', saleId),
            if (transaction.id.isNotEmpty)
              _detailRow('ID de transacción', transaction.id),
          ],
        ),
      ),
    );
  }

  static bool _isCredit(AppTransaction tx, String walletId) {
    final w = walletId.trim().toLowerCase();
    final r = (tx.recipientId ?? '').trim().toLowerCase();
    if (w.isNotEmpty && r.isNotEmpty) return r == w;
    return tx.isPhysicalSale ||
        tx.type == TransactionType.royaltyPayout ||
        tx.type == TransactionType.deposit ||
        tx.type == TransactionType.coupon ||
        tx.type == TransactionType.loyaltyPoints ||
        tx.type == TransactionType.refund;
  }

  Widget _detailRow(String label, String value, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 145,
            child: Text(
              label,
              style: const TextStyle(color: Colors.white54, fontSize: 13),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: highlight ? const Color(0xFF4ADE80) : Colors.white,
                fontSize: 13.5,
                fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
