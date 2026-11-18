import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:mais_financeiro/services/auth_service.dart';

class OfferLoad {
  const OfferLoad({required this.packages, this.problem});

  final List<Package> packages;
  final String? problem;
}

class PurchaseService {
  static const _googleApiKey = 'goog_vURmLBofLLDVOvFdTgPcEgvZGPF';
  static const _appleApiKey = 'appl_sua_chave_aqui';

  static const String entitlementId = 'financeiro_premium_lifetime';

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
    await init();
    final userId = AuthService.instance.currentUser?.id;
    if (userId != null) {
      await Purchases.logIn(userId);
    }
  }

  static Future<bool> isPremium() async {
    try {
      await init();
      CustomerInfo customerInfo = await Purchases.getCustomerInfo();
      return customerInfo.entitlements.all[entitlementId]?.isActive ?? false;
    } on PlatformException catch (e) {
      debugPrint('Erro ao verificar premium: $e');
      return false;
    }
  }

  static Future<int> sharingLimit() async {
    bool premium = await isPremium();
    return premium ? 999 : 0;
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
      default:
        return detail.isEmpty
            ? 'Não foi possível carregar a oferta.'
            : detail;
    }
  }

  static Future<bool> comprarPacote(Package package) async {
    try {
      CustomerInfo customerInfo = await Purchases.purchasePackage(package);
      return customerInfo.entitlements.all[entitlementId]?.isActive ?? false;
    } on PlatformException catch (e) {
      var errorCode = PurchasesErrorHelper.getErrorCode(e);
      if (errorCode != PurchasesErrorCode.purchaseCancelledError) {
        debugPrint('Erro na compra: $e');
      }
      return false;
    }
  }
}
