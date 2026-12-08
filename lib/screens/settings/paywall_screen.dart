import 'package:flutter/material.dart';
import 'package:purchases_flutter/purchases_flutter.dart' hide PurchaseResult;
import 'package:mais_financeiro/services/purchase_service.dart';

class PaywallScreen extends StatefulWidget {
  const PaywallScreen({super.key});

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  Package? _lifetimePackage;
  String? _offerProblem;
  bool _isLoading = true;
  bool _isPurchasing = false;

  @override
  void initState() {
    super.initState();
    _loadOffering();
  }

  Future<void> _loadOffering() async {
    if (mounted && !_isLoading) {
      setState(() => _isLoading = true);
    }
    try {
      final offer = await PurchaseService.fetchOffers();
      final packages = offer.packages;

      if (packages.isEmpty) {
        if (mounted) {
          setState(() {
            _lifetimePackage = null;
            _offerProblem = offer.problem;
            _isLoading = false;
          });
        }
        return;
      }

      final preferred = PurchaseService.preferredOfferType(
        packages.map((package) => package.packageType).toList(),
      );
      final package = preferred == null
          ? null
          : packages.firstWhere((item) => item.packageType == preferred);

      if (mounted) {
        setState(() {
          _lifetimePackage = package;
          _offerProblem = package == null
              ? 'A oferta da Play Store não é o plano vitalício.'
              : null;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Erro no Paywall: $e');
      if (mounted) {
        setState(() {
          _offerProblem = 'Não foi possível carregar a oferta. $e';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _fazerCompra() async {
    if (_lifetimePackage == null) return;
    await _runPurchase(
      () => PurchaseService.comprarPacote(_lifetimePackage!),
    );
  }

  Future<void> _restaurar() async {
    await _runPurchase(PurchaseService.restaurarCompra);
  }

  Future<void> _runPurchase(Future<PurchaseResult> Function() action) async {
    setState(() => _isPurchasing = true);
    final result = await action();
    if (!mounted) return;
    setState(() => _isPurchasing = false);
    if (result.active) {
      Navigator.pop(context, true);
      return;
    }
    final message = result.message;
    if (message != null && message.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(24, 32, 24, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.workspace_premium,
              size: 48,
              color: Colors.green.shade700,
            ),
          ),
          SizedBox(height: 20),

          Text(
            "Seja Premium Para Sempre",
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.green.shade900,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 8),
          Text(
            "Pague uma única vez. Tenha controle total pelo celular e pelo computador.",
            style: TextStyle(
              fontSize: 15,
              color: Colors.grey.shade600,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),

          SizedBox(height: 24),

          _buildBenefit(
            Icons.all_inclusive,
            "Acesso Vitalício (Sem mensalidades)",
          ),
          _buildBenefit(
            Icons.family_restroom,
            "Compartilhamento Familiar Ilimitado",
          ),
          _buildBenefit(
            Icons.dashboard_customize,
            "Acesso à Versão Web com Dashboards",
          ),
          _buildBenefit(Icons.sync, "Sincronização em Tempo Real"),

          SizedBox(height: 32),

          _isLoading
              ? CircularProgressIndicator(color: Colors.green)
              : _lifetimePackage == null
              ? Column(
                  children: [
                    Text(
                      _offerProblem ?? "Oferta indisponível no momento",
                      style: TextStyle(color: Colors.red.shade700, height: 1.35),
                      textAlign: TextAlign.center,
                    ),
                    TextButton(
                      onPressed: _loadOffering,
                      child: const Text("Tentar novamente"),
                    ),
                  ],
                )
              : SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isPurchasing ? null : _fazerCompra,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade700,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 4,
                    ),
                    child: Column(
                      children: [
                        Text(
                          "GARANTIR ACESSO AGORA",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          "Apenas ${_lifetimePackage!.storeProduct.priceString}",
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.green.shade100,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          if (!_isLoading)
            TextButton(
              onPressed: _isPurchasing ? null : _restaurar,
              child: const Text('Já comprei'),
            ),

        ],
      ),
    );
  }

  Widget _buildBenefit(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        children: [
          Icon(icon, color: Colors.green.shade600, size: 22),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
