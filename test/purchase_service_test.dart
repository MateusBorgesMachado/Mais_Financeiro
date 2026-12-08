import 'package:flutter_test/flutter_test.dart';
import 'package:mais_financeiro/services/purchase_service.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

void main() {
  const productId = 'financeiro_lifetime';
  const purchasedAt = '2026-12-01T00:00:00Z';

  CustomerInfo customer({
    bool active = true,
    String product = productId,
    List<StoreTransaction> transactions = const [],
    String originalPurchaseDate = purchasedAt,
  }) {
    final entitlement = EntitlementInfo(
      PurchaseService.entitlementId,
      active,
      false,
      originalPurchaseDate,
      originalPurchaseDate,
      product,
      false,
    );
    return CustomerInfo(
      EntitlementInfos(
        {PurchaseService.entitlementId: entitlement},
        active ? {PurchaseService.entitlementId: entitlement} : {},
      ),
      const {},
      const [],
      [product],
      transactions,
      purchasedAt,
      'user',
      const {},
      purchasedAt,
    );
  }

  test('a compra já conhecida ainda devolve o id para gravar o premium', () {
    final info = customer(
      transactions: const [
        StoreTransaction('GPA.111', productId, purchasedAt),
      ],
    );

    expect(PurchaseService.grantTransactionId(info), 'GPA.111');
  });

  test('usa a transação mais recente do produto vitalício', () {
    final info = customer(
      transactions: const [
        StoreTransaction('GPA.old', productId, '2026-01-01T00:00:00Z'),
        StoreTransaction('GPA.other', 'outro_produto', purchasedAt),
        StoreTransaction('GPA.new', productId, purchasedAt),
      ],
    );

    expect(PurchaseService.grantTransactionId(info), 'GPA.new');
  });

  test('transação sem id usa produto e data da compra', () {
    final info = customer(
      transactions: const [
        StoreTransaction('  ', productId, purchasedAt),
      ],
    );

    expect(
      PurchaseService.grantTransactionId(info),
      '$productId:$purchasedAt',
    );
  });

  test('entitlement inativo não gera id de premium', () {
    final info = customer(
      active: false,
      transactions: const [
        StoreTransaction('GPA.111', productId, purchasedAt),
      ],
    );

    expect(PurchaseService.grantTransactionId(info), isNull);
  });

  test('a oferta escolhe o vitalício e recusa pacotes mistos sem ele', () {
    expect(
      PurchaseService.preferredOfferType([
        PackageType.monthly,
        PackageType.lifetime,
      ]),
      PackageType.lifetime,
    );
    expect(
      PurchaseService.preferredOfferType([PackageType.custom]),
      PackageType.custom,
    );
    expect(
      PurchaseService.preferredOfferType([
        PackageType.monthly,
        PackageType.annual,
      ]),
      isNull,
    );
  });
}
