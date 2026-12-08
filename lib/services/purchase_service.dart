import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:mais_financeiro/services/auth_service.dart';
import 'package:mais_financeiro/services/neon_data.dart';

class OfferLoad {
  const OfferLoad({required this.packages, this.problem});

  final List<Package> packages;
  final String? problem;
}

class PurchaseResult {
  const PurchaseResult({required this.active, this.message});

  final bool active;
  final String? message;
}

class PurchaseService {
  static const _googleApiKey = 'goog_vURmLBofLLDVOvFdTgPcEgvZGPF';
  static const _appleApiKey = 'appl_sua_chave_aqui';

  static const String entitlementId = 'financeiro_premium_lifetime';

  static bool _premium = false;
  static bool get isPremium => _premium;

  static Future<void>? _ready;

  static Future<void> init() {
    final pending = _ready;
    if (pending != null) return pending;

    late final Future<void> future;
    future = _configure().catchError((Object error, StackTrace stack) {
      if (identical(_ready, future)) _ready = null;
      Error.throwWithStackTrace(error, stack);
    });
    _ready = future;
    return future;
  }

  static Future<void> _configure() async {
    await Purchases.setLogLevel(kDebugMode ? LogLevel.debug : LogLevel.info);

    PurchasesConfiguration? configuration;
    if (Platform.isAndroid) {
      configuration = PurchasesConfiguration(_googleApiKey);
    } else if (Platform.isIOS) {
      configuration = PurchasesConfiguration(_appleApiKey);
    }

    if (configuration != null) {
      await Purchases.configure(configuration);
    }
  }

  static Future<void> login() async {
    try {
      await init();
      final userId = AuthService.instance.currentUser?.id;
      if (userId != null && await Purchases.appUserID != userId) {
        await Purchases.logIn(userId);
      }
    } on PlatformException catch (e) {
      debugPrint('Erro ao identificar usuário no RevenueCat: $e');
    } finally {
      await _readPremium();
      await _syncPremiumFromStore();
    }
  }

  static Future<void> logout() async {
    _premium = false;
    try {
      await init();
      if (await Purchases.isAnonymous) return;
      await Purchases.logOut();
    } on PlatformException catch (e) {
      debugPrint('Erro ao sair do RevenueCat: $e');
    }
  }

  static Future<void> _readPremium() async {
    if (AuthService.instance.currentUser?.id == null) {
      _premium = false;
      return;
    }
    try {
      _premium = await NeonData.myPremium();
    } catch (error) {
      debugPrint('Erro ao verificar premium: $error');
      _premium = false;
    }
  }

  static Future<int> sharingLimit() async {
    return isPremium ? 999 : 0;
  }

  static Future<void> _syncPremiumFromStore() async {
    if (_premium || AuthService.instance.currentUser?.id == null) return;
    try {
      final info = await Purchases.getCustomerInfo();
      final transactionId = grantTransactionId(info);
      if (transactionId == null) return;
      await NeonData.markPremium(transactionId);
      _premium = true;
    } catch (error) {
      debugPrint('Erro ao sincronizar premium: $error');
    }
  }

  /// Id da compra vitalícia ativa, inclusive quando a Play já a conhecia.
  @visibleForTesting
  static String? grantTransactionId(CustomerInfo info) {
    final entitlement = info.entitlements.all[entitlementId];
    if (entitlement == null || !entitlement.isActive) return null;

    final productId = entitlement.productIdentifier;
    final transactions = info.nonSubscriptionTransactions;
    for (var i = transactions.length - 1; i >= 0; i--) {
      final transaction = transactions[i];
      if (transaction.productIdentifier != productId) continue;
      final id = transaction.transactionIdentifier.trim();
      if (id.isNotEmpty) return id;
    }

    final date = entitlement.originalPurchaseDate.trim();
    if (productId.trim().isEmpty || date.isEmpty) return null;
    return '${productId.trim()}:$date';
  }

  /// Prefere o pacote vitalício. Um pacote único também serve.
  /// Vários pacotes sem vitalício não escolhem um produto errado.
  static PackageType? preferredOfferType(List<PackageType> types) {
    if (types.contains(PackageType.lifetime)) return PackageType.lifetime;
    if (types.length == 1) return types.single;
    return null;
  }

  static Future<OfferLoad> fetchOffers() async {
    try {
      await init();
      final offerings = await Purchases.getOfferings();
      final packages = _packagesFrom(offerings);
      if (packages.isEmpty) {
        final problem = _emptyOfferMessage(offerings);
        debugPrint(problem);
        return OfferLoad(packages: const [], problem: problem);
      }
      return OfferLoad(packages: packages);
    } on PlatformException catch (error) {
      final problem = _purchaseErrorMessage(error);
      debugPrint('Erro ao buscar ofertas: $problem');
      return OfferLoad(packages: const [], problem: problem);
    } catch (error) {
      final problem = 'Não foi possível carregar a oferta. $error';
      debugPrint(problem);
      return OfferLoad(packages: const [], problem: problem);
    }
  }

  static List<Package> _packagesFrom(Offerings offerings) {
    final current = offerings.current;
    if (current != null && current.availablePackages.isNotEmpty) {
      return current.availablePackages;
    }

    for (final offering in offerings.all.values) {
      if (offering.availablePackages.isNotEmpty) {
        debugPrint(
          'RevenueCat: usando a oferta ${offering.identifier} '
          'porque a Current não tem produtos.',
        );
        return offering.availablePackages;
      }
    }
    return const [];
  }

  static String _emptyOfferMessage(Offerings offerings) {
    if (offerings.all.isEmpty) {
      return 'O RevenueCat não devolveu ofertas. Confira se a chave do Android está no app certo e se existe uma oferta Current.';
    }

    final current = offerings.current;
    if (current == null) {
      final names = offerings.all.keys.join(', ');
      return 'Nenhuma oferta está marcada como Current no RevenueCat. Ofertas encontradas: $names.';
    }

    return 'A Play Store não devolveu o produto da oferta "${current.identifier}". '
        'Instale o app por uma faixa de teste, com a mesma assinatura publicada, e deixe o produto vitalício ativo.';
  }

  static String _purchaseErrorMessage(PlatformException error) {
    final code = PurchasesErrorHelper.getErrorCode(error);
    final detail = error.message ?? '';
    switch (code) {
      case PurchasesErrorCode.configurationError:
        return 'Configuração do RevenueCat ou da Play Store inválida. $detail';
      case PurchasesErrorCode.networkError:
      case PurchasesErrorCode.offlineConnectionError:
        return 'Sem conexão para carregar a oferta.';
      case PurchasesErrorCode.invalidCredentialsError:
        return 'A chave do RevenueCat foi recusada.';
      case PurchasesErrorCode.storeProblemError:
        return 'A Play Store não respondeu. $detail';
      case PurchasesErrorCode.productNotAvailableForPurchaseError:
        return 'O produto não está disponível para compra nesta conta.';
      case PurchasesErrorCode.purchaseNotAllowedError:
        return 'A Play Store bloqueou a compra neste aparelho. '
            'Desinstale esta versão, instale o app pelo link da faixa de teste '
            'e entre na Play Store com a conta de licença. '
            'A compra de teste, sem cobrança, só aparece depois que a oferta carregar.';
      default:
        return detail.isEmpty
            ? 'Não foi possível carregar a oferta.'
            : detail;
    }
  }

  static Future<PurchaseResult> comprarPacote(Package package) async {
    try {
      await login();
      final result = await Purchases.purchase(PurchaseParams.package(package));
      return await _activate(result.customerInfo);
    } on PlatformException catch (error) {
      return _fromPlatformError(error);
    } catch (error) {
      return _fromSaveError(error);
    }
  }

  static Future<PurchaseResult> restaurarCompra() async {
    try {
      await login();
      if (isPremium) return const PurchaseResult(active: true);
      final info = await Purchases.restorePurchases();
      return await _activate(info);
    } on PlatformException catch (error) {
      return _fromPlatformError(error);
    } catch (error) {
      return _fromSaveError(error);
    }
  }

  static Future<PurchaseResult> _activate(CustomerInfo info) async {
    final transactionId = grantTransactionId(info);
    if (transactionId == null) {
      return const PurchaseResult(
        active: false,
        message: 'A compra não ativou o premium.',
      );
    }
    await NeonData.markPremium(transactionId);
    _premium = true;
    return const PurchaseResult(active: true);
  }

  static Future<PurchaseResult> _fromPlatformError(PlatformException error) async {
    final code = PurchasesErrorHelper.getErrorCode(error);
    if (code == PurchasesErrorCode.purchaseCancelledError) {
      return const PurchaseResult(active: false);
    }
    if (code == PurchasesErrorCode.productAlreadyPurchasedError) {
      try {
        if (isPremium) return const PurchaseResult(active: true);
        final info = await Purchases.restorePurchases();
        return await _activate(info);
      } on PlatformException catch (restoreError) {
        debugPrint('Erro ao restaurar compra: $restoreError');
        return PurchaseResult(
          active: false,
          message: _purchaseErrorMessage(restoreError),
        );
      } catch (restoreError) {
        return _fromSaveError(restoreError);
      }
    }
    debugPrint('Erro na compra: $error');
    return PurchaseResult(active: false, message: _purchaseErrorMessage(error));
  }

  static PurchaseResult _fromSaveError(Object error) {
    debugPrint('Erro ao gravar premium: $error');
    final message = error.toString().replaceFirst('Exception: ', '');
    return PurchaseResult(active: false, message: message);
  }
}
