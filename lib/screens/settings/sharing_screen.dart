import 'package:flutter/material.dart';
import 'package:mais_financeiro/models/share.dart';
import 'package:mais_financeiro/repositories/share_repository.dart';
import 'package:mais_financeiro/screens/settings/paywall_screen.dart';
import 'package:mais_financeiro/services/purchase_service.dart';
import 'package:mais_financeiro/validators.dart';

class SharingScreen extends StatefulWidget {
  const SharingScreen({super.key});

  @override
  State<SharingScreen> createState() => _SharingScreenState();
}

class _SharingScreenState extends State<SharingScreen> {
  final _emailController = TextEditingController();
  final _shares = ShareRepository();
  bool _isLoading = true;
  bool _isPremium = false;
  List<Share> _sentShares = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final premium = await PurchaseService.isPremium();
    if (!mounted) return;
    setState(() {
      _isPremium = premium;
      _isLoading = true;
    });
    try {
      final sent = await _shares.listSent();
      if (!mounted) return;
      setState(() => _sentShares = sent);
    } catch (error) {
      _showError('Erro ao carregar compartilhamentos: $error');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _sendInvite() async {
    final email = _emailController.text.trim().toLowerCase();
    if (!isValidEmailAddress(email)) {
      _showError('Informe um e-mail válido.');
      return;
    }
    if (!_isPremium) {
      await _openPaywall();
      return;
    }

    setState(() => _isLoading = true);
    try {
      final result = await _shares.sendInvite(email);
      if (!result.isSuccess) {
        _showError(result.errorMessage ?? 'Não foi possível enviar o convite.');
        return;
      }
      _emailController.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Convite enviado com sucesso!')),
      );
      await _load();
    } catch (error) {
      _showError('Erro ao enviar convite: $error');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _remove(String id) async {
    try {
      await _shares.remove(id);
      await _load();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erro ao remover.')),
      );
    }
  }

  Future<void> _openPaywall() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const PaywallScreen(),
    );
    final premium = await PurchaseService.isPremium();
    if (mounted) setState(() => _isPremium = premium);
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Compartilhamento Familiar')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _PremiumBanner(isPremium: _isPremium, onSubscribe: _openPaywall),
            const SizedBox(height: 24),
            const Text(
              'Adicionar Membro da Família',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _emailController,
                    decoration: InputDecoration(
                      hintText: 'E-mail do convidado',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: _isLoading ? null : _sendInvite,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    shape: const CircleBorder(),
                    padding: const EdgeInsets.all(14),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: 32),
            const Text(
              'Pessoas com acesso aos seus dados:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _sentShares.isEmpty
                  ? const Center(
                      child: Text(
                        'Ninguém ainda.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.builder(
                      itemCount: _sentShares.length,
                      itemBuilder: (context, index) {
                        final share = _sentShares[index];
                        final accepted = share.status == ShareStatus.accepted;
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: accepted
                                  ? Colors.green.shade100
                                  : Colors.orange.shade100,
                              child: const Icon(Icons.person, color: Colors.black54),
                            ),
                            title: Text(
                              share.inviteeEmail.isEmpty
                                  ? 'Sem email'
                                  : share.inviteeEmail,
                            ),
                            subtitle: Text(
                              accepted ? 'Acesso Permitido' : 'Convite Pendente',
                              style: TextStyle(
                                color: accepted ? Colors.green : Colors.orange,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                            trailing: IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                              onPressed: () => _remove(share.id),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PremiumBanner extends StatelessWidget {
  final bool isPremium;
  final VoidCallback onSubscribe;

  const _PremiumBanner({required this.isPremium, required this.onSubscribe});

  @override
  Widget build(BuildContext context) {
    final color = isPremium ? Colors.green : Colors.orange;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.shade200),
      ),
      child: Row(
        children: [
          Icon(isPremium ? Icons.verified : Icons.lock, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isPremium ? 'Conta Premium Ativa' : 'Funcionalidade Premium',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  isPremium
                      ? 'Você pode compartilhar sua conta.'
                      : 'Adquira o Premium para compartilhar.',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
          if (!isPremium)
            TextButton(onPressed: onSubscribe, child: const Text('ASSINAR')),
        ],
      ),
    );
  }
}
