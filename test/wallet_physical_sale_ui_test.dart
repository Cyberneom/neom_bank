import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neom_bank/ui/wallet_controller.dart';
import 'package:neom_bank/ui/wallet_history_page.dart';
import 'package:neom_core/app_config.dart';
import 'package:neom_core/data/firestore/transaction_firestore.dart';
import 'package:neom_core/domain/model/app_transaction.dart';
import 'package:neom_core/domain/model/app_user.dart';
import 'package:neom_core/domain/model/wallet.dart';
import 'package:neom_core/domain/repository/wallet_repository.dart';
import 'package:neom_core/domain/use_cases/user_service.dart';
import 'package:neom_core/utils/enums/app_currency.dart';
import 'package:neom_core/utils/enums/app_in_use.dart';
import 'package:neom_core/utils/enums/transaction_status.dart';
import 'package:neom_core/utils/enums/transaction_type.dart';
import 'package:neom_core/utils/enums/wallet_status.dart';
import 'package:sint/sint.dart';

class _FakeUserService implements UserService {
  @override
  AppUser user;

  _FakeUserService(this.user);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeWalletRepo implements WalletRepository {
  final Wallet? wallet;
  _FakeWalletRepo(this.wallet);

  @override
  Future<Wallet?> getWallet(String walletId) async => wallet;

  @override
  Future<Wallet?> getOrCreate(String walletId) async => wallet;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeTxFs implements TransactionFirestore {
  final Map<String, AppTransaction> txs;
  _FakeTxFs(this.txs);

  @override
  Future<Map<String, AppTransaction>> retrieveByEmail(String email) async => txs;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestAssetBundle extends CachingAssetBundle {
  static final Uint8List _transparentPng = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
  );

  @override
  Future<ByteData> load(String key) async {
    if (key.endsWith('.png') || key.endsWith('.jpg')) {
      return ByteData.sublistView(_transparentPng);
    }
    if (key == 'AssetManifest.json') {
      return ByteData.sublistView(Uint8List.fromList(utf8.encode('{}')));
    }
    if (key == 'AssetManifest.bin') {
      return const StandardMessageCodec().encodeMessage(<String, List<Object?>>{})!;
    }
    return rootBundle.load(key);
  }
}

void main() {
  tearDown(() {
    Sint.reset();
    AppConfig.instance.appInUse = AppInUse.e;
  });

  group('WalletController & WalletHistoryPage — Physical POS book sales', () {
    AppTransaction samplePosSale() => AppTransaction(
          id: 'tx_pos_1',
          type: TransactionType.physicalSale,
          amount: 40.0, // $200 MXN / $5 per EMXI Coin
          currency: AppCurrency.appCoin,
          senderId: 'appBank',
          recipientId: 'autor@emxi.org',
          orderId: 'sale_fil_001',
          status: TransactionStatus.completed,
          description: 'Venta física: "Ecos del Tiempo" x2 · FIL Guadalajara 2026',
          createdTime: DateTime(2026, 11, 29, 16, 30).millisecondsSinceEpoch,
          metadata: <String, dynamic>{
            'source': 'pos',
            'saleId': 'sale_fil_001',
            'bookId': 'book_42',
            'bookTitle': 'Ecos del Tiempo',
            'authorName': 'Elena Ríos',
            'quantity': 2,
            'unitPriceMxn': 100.0,
            'grossAmountMxn': 200.0,
            'finalAmountMxn': 200.0,
            'authorSharePct': 100.0,
            'authorAmountMxn': 200.0,
            'appCoinsCredited': 40.0,
            'coinToMxn': 5.0,
            'nodeName': 'FIL Guadalajara 2026',
            'paymentMethod': 'tarjeta',
            'cardAuthCode': 'AUTH9912',
            'buyerName': 'Carlos Méndez',
            'notes': 'Stand H12 firmado',
            'totalCopiesSold': 14,
          },
        );

    AppTransaction sampleNupaleRoyalty() => AppTransaction(
          id: 'tx_nupale_1',
          type: TransactionType.royaltyPayout,
          amount: 12.5,
          currency: AppCurrency.appCoin,
          senderId: 'appBank',
          recipientId: 'autor@emxi.org',
          orderId: 'royalty_2026_10_autor%40emxi.org',
          status: TransactionStatus.completed,
          description: 'Regalías NUPALE Octubre 2026',
          createdTime: DateTime(2026, 11, 1, 3, 0).millisecondsSinceEpoch,
        );

    test('aggregates physical book sales vs digital royalties and filters cleanly', () async {
      AppConfig.instance.appInUse = AppInUse.e;
      Sint.put<UserService>(_FakeUserService(AppUser(email: 'autor@emxi.org')));

      final posTx = samplePosSale();
      final nupaleTx = sampleNupaleRoyalty();
      final controller = WalletController(
        walletRepository: _FakeWalletRepo(
          Wallet(
            id: 'autor@emxi.org',
            balance: 52.5,
            status: WalletStatus.active,
          ),
        ),
        transactionFirestore: _FakeTxFs({
          posTx.id: posTx,
          nupaleTx.id: nupaleTx,
        }),
        autoLoad: false,
      );
      Sint.put<WalletController>(controller);

      await controller.loadWallet();
      await controller.loadTransactions();

      expect(controller.physicalSalesCount, 1);
      expect(controller.physicalCopiesSold, 2);
      expect(controller.physicalSalesMxn, closeTo(200.0, 0.01));
      expect(controller.physicalSalesCoins, closeTo(40.0, 0.01));
      expect(controller.digitalRoyaltiesCoins, closeTo(12.5, 0.01));
      expect(controller.digitalRoyaltiesMxn, closeTo(62.5, 0.01));

      controller.setFilter(WalletTransactionFilter.physicalSales);
      expect(controller.filteredTransactions, hasLength(1));
      expect(controller.filteredTransactions.single.id, 'tx_pos_1');

      controller.setFilter(WalletTransactionFilter.royalties);
      expect(controller.filteredTransactions, hasLength(1));
      expect(controller.filteredTransactions.single.id, 'tx_nupale_1');
    });

    testWidgets('WalletHistoryPage displays physical sale summary, filter chips, and opens rich detail sheet on tap without overflow', (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      AppConfig.instance.appInUse = AppInUse.e;
      Sint.put<UserService>(_FakeUserService(AppUser(email: 'autor@emxi.org')));

      final posTx = samplePosSale();
      final nupaleTx = sampleNupaleRoyalty();
      final controller = WalletController(
        walletRepository: _FakeWalletRepo(
          Wallet(
            id: 'autor@emxi.org',
            balance: 52.5,
            status: WalletStatus.active,
          ),
        ),
        transactionFirestore: _FakeTxFs({
          posTx.id: posTx,
          nupaleTx.id: nupaleTx,
        }),
        autoLoad: false,
      );
      controller.wallet = Wallet(
        id: 'autor@emxi.org',
        balance: 52.5,
        status: WalletStatus.active,
      );
      controller.transactions = {
        posTx.id: posTx,
        nupaleTx.id: nupaleTx,
      };
      controller.isLoading.value = false;
      Sint.put<WalletController>(controller);

      await tester.pumpWidget(
        DefaultAssetBundle(
          bundle: _TestAssetBundle(),
          child: const SintMaterialApp(home: WalletHistoryPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Ingresos y Ventas Físicas'), findsOneWidget);
      expect(find.text('Estadísticas NUPALE'), findsOneWidget);
      expect(find.textContaining('52.50'), findsOneWidget);
      expect(find.textContaining('Ecos del Tiempo (x2)'), findsOneWidget);
      expect(find.text('Venta física POS'), findsOneWidget);

      // Tap the physical sale tile to inspect full POS sale breakdown
      await tester.tap(find.textContaining('Ecos del Tiempo (x2)'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Venta física de libro'), findsOneWidget);
      expect(find.text('FIL Guadalajara 2026'), findsOneWidget);
      expect(find.text('2 (14 acumulados en total)'), findsOneWidget);

      // Scroll inside the detail bottom sheet to verify lower metadata rows
      final sheetScrollable = find.descendant(
        of: find.byType(DraggableScrollableSheet),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('sale_fil_001'),
        200,
        scrollable: sheetScrollable,
      );
      await tester.pumpAndSettle();

      expect(find.text('Tarjeta'), findsOneWidget);
      expect(find.text('Carlos Méndez'), findsOneWidget);
      expect(find.text('AUTH9912'), findsOneWidget);
      expect(find.text('Stand H12 firmado'), findsOneWidget);
      expect(find.text('sale_fil_001'), findsOneWidget);
    });
  });
}
