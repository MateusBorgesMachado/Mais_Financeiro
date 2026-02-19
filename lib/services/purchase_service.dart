import 'dart:io';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:mais_financeiro/services/auth_service.dart';

class PurchaseService {
  static const _googleApiKey = 'goog_vURmLBofLLDVOvFdTgPcEgvZGPF'; // Sua chave
  static const _appleApiKey = 'appl_sua_chave_aqui';

  static const String entitlementId = 'financeiro_premium_lifetime';

  static Future<void> init() async {
    await Purchases.setLogLevel(LogLevel.debug);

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
    final userId = AuthService.instance.currentUser?.id;
    if (userId != null) {
      await Purchases.logIn(userId);
    }
  }

  /// Verifica se é Premium (Vitalício)
  static Future<bool> isPremium() async {
    try {
      CustomerInfo customerInfo = await Purchases.getCustomerInfo();
      return customerInfo.entitlements.all[entitlementId]?.isActive ?? false;
    } on PlatformException catch (e) {
      print("Erro ao verificar premium: $e");
      return false;
    }
  }

  // Retorna o limite de compartilhamento
  // 0 = Grátis (Bloqueado)
  // 999 = Premium Vitalício (Liberado)
  static Future<int> getLimiteCompartilhamento() async {
    bool premium = await isPremium();
    return premium ? 999 : 0;
  }

  static Future<List<Package>> fetchOffers() async {
    try {
      Offerings offerings = await Purchases.getOfferings();
      if (offerings.current != null &&
          offerings.current!.availablePackages.isNotEmpty) {
        return offerings.current!.availablePackages;
      } else {
        return [];
      }
    } catch (e) {
      return [];
    }
  }

  static Future<bool> comprarPacote(Package package) async {
    try {
      CustomerInfo customerInfo = await Purchases.purchasePackage(package);
      return customerInfo.entitlements.all[entitlementId]?.isActive ?? false;
    } on PlatformException catch (e) {
      var errorCode = PurchasesErrorHelper.getErrorCode(e);
      if (errorCode != PurchasesErrorCode.purchaseCancelledError) {
        print("Erro na compra: $e");
      }
      return false;
    }
  }
}
