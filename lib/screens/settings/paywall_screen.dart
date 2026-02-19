import 'package:flutter/material.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:mais_financeiro/services/purchase_service.dart';

class PaywallScreen extends StatefulWidget {
  @override
  _PaywallScreenState createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  Package? _lifetimePackage;
  bool _isLoading = true;
  bool _isPurchasing = false;

  @override
  void initState() {
    super.initState();
    _loadOffering();
  }

  Future<void> _loadOffering() async {
    try {
      final packages = await PurchaseService.fetchOffers();

      if (packages.isEmpty) {
        // Se a lista estiver vazia, para o carregamento e avisa
        if (mounted) {
          setState(() {
            _lifetimePackage = null;
            _isLoading = false;
          });
        }
        return;
      }

      // Tenta encontrar o pacote vitalício (ou pega o primeiro disponível)
      final package = packages.firstWhere(
        (p) => p.packageType == PackageType.lifetime,
        orElse: () =>
            packages.first, // Agora é seguro pois checamos isEmpty antes
      );

      if (mounted) {
        setState(() {
          _lifetimePackage = package;
          _isLoading = false;
        });
      }
    } catch (e) {
      print("Erro no Paywall: $e");
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _fazerCompra() async {
    if (_lifetimePackage == null) return;

    setState(() => _isPurchasing = true);

    bool sucesso = await PurchaseService.comprarPacote(_lifetimePackage!);

    setState(() => _isPurchasing = false);

    if (sucesso && mounted) {
      Navigator.pop(context, true);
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
          // Ícone de destaque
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

          // Lista de Benefícios
          _buildBenefit(
            Icons.all_inclusive,
            "Acesso Vitalício (Sem mensalidades)",
          ),
          _buildBenefit(
            Icons.family_restroom,
            "Compartilhamento Familiar Ilimitado",
          ),
          // ✅ AQUI ESTÁ A NOVA LINHA:
          _buildBenefit(
            Icons.dashboard_customize,
            "Acesso à Versão Web com Dashboards",
          ),
          _buildBenefit(Icons.sync, "Sincronização em Tempo Real"),

          SizedBox(height: 32),

          // Botão de Compra
          _isLoading
              ? CircularProgressIndicator(color: Colors.green)
              : _lifetimePackage == null
              ? Text(
                  "Oferta indisponível no momento",
                  style: TextStyle(color: Colors.red),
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

          SizedBox(height: 16),
          TextButton(
            onPressed: () async {
              await Purchases.restorePurchases();
              Navigator.pop(context);
            },
            child: Text(
              "Já comprou? Restaurar agora",
              style: TextStyle(color: Colors.grey),
            ),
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
