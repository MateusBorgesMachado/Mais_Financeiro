import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mais_financeiro/config/neon_config.dart';
import 'package:mais_financeiro/models/bank.dart';
import 'package:mais_financeiro/models/share.dart';
import 'package:mais_financeiro/models/transaction.dart';
import 'package:mais_financeiro/money.dart';
import 'package:mais_financeiro/repositories/bank_repository.dart';
import 'package:mais_financeiro/repositories/share_repository.dart';
import 'package:mais_financeiro/repositories/suggestion_repository.dart';
import 'package:mais_financeiro/screens/home/bank_form_screen.dart';
import 'package:mais_financeiro/screens/home/delete_bank_screen.dart';
import 'package:mais_financeiro/screens/home/statement_screen.dart';
import 'package:mais_financeiro/screens/home/transaction_form_screen.dart';
import 'package:mais_financeiro/screens/settings/paywall_screen.dart';
import 'package:mais_financeiro/services/auth_service.dart';
import 'package:mais_financeiro/services/purchase_service.dart';
import 'package:mais_financeiro/theme/app_theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final BankRepository _banks = BankRepository();
  final ShareRepository _shares = ShareRepository();

  List<Bank> _banksList = [];
  List<Share> _receivedShares = [];
  String _displayName = 'Usuário';
  bool _isLoading = false;
  String? _errorMessage;
  Timer? _inviteTimer;

  List<Share> get _pendingInvites => _receivedShares
      .where((share) => share.status == ShareStatus.pending)
      .toList();

  List<Transaction> get _allTransactions => [
    for (final bank in _banksList) ...bank.transactions,
  ];

  int get _totalBalance => _banksList.fold<int>(
    0,
    (total, bank) => total + bank.currentBalance,
  );

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _loadInitialData();
    _inviteTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      _refreshInvites();
    });
  }

  @override
  void dispose() {
    _inviteTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    try {
      final user =
          AuthService.instance.currentUser ??
          await AuthService.instance.loadSavedUser();
      if (user != null && user.name.trim().isNotEmpty) {
        _displayName = user.name;
      }
    } catch (error) {
      debugPrint('Erro ao carregar nome: $error');
    }
    if (mounted) await _loadData();
  }

  Future<void> _loadData() async {
    if (!NeonConfig.isConfigured) {
      setState(() {
        _errorMessage =
            'Configure NEON_AUTH_URL e NEON_DATA_API_URL com --dart-define.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final banks = await _banks.getBanks();
      final invites = await _shares.listReceived();
      if (!mounted) return;
      setState(() {
        _banksList = banks;
        _receivedShares = invites;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Erro ao carregar dados: $error';
      });
    }
  }

  Future<void> _refreshInvites() async {
    if (!mounted || _isLoading) return;
    try {
      final invites = await _shares.listReceived();
      if (!mounted) return;
      setState(() => _receivedShares = invites);
    } catch (error) {
      debugPrint('Erro ao atualizar convites: $error');
    }
  }

  Future<void> _addBank(Bank bank) async {
    setState(() => _isLoading = true);
    try {
      await _banks.createBank(bank);
      await _loadData();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Erro ao adicionar banco: $error';
      });
    }
  }

  Future<void> _removeBank(Bank bank) async {
    setState(() => _isLoading = true);
    try {
      await _banks.deleteBank(bank.id);
      await _loadData();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Erro ao remover banco: $error';
      });
    }
  }

  Future<void> _addTransaction(String bankId, Transaction transaction) async {
    setState(() => _isLoading = true);
    try {
      await _banks.addTransaction(bankId, transaction);
      await _loadData();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Erro ao adicionar transação: $error';
      });
    }
  }

  String get _firstName {
    final name = _displayName.trim();
    if (name.isEmpty) return 'Usuário';
    return name.split(' ').first;
  }

  Future<void> _respondToInvite(String id, ShareStatus status) async {
    try {
      await _shares.respond(id, status);
      if (!mounted) return;
      final message = status == ShareStatus.accepted
          ? 'Convite aceito! Agora você pode acessar os dados compartilhados.'
          : 'Convite recusado.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      await _loadData();
    } catch (error) {
      debugPrint('Erro ao responder convite: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erro ao responder convite.')),
      );
    }
  }

  void _showInvites() {
    final pending = _pendingInvites;
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Convites Pendentes',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.green.shade800,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.grey),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (pending.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 30),
                  child: Center(child: Text('Nenhum convite pendente.')),
                )
              else
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: pending.length,
                    itemBuilder: (context, index) {
                      final invite = pending[index];
                      return Card(
                        elevation: 2,
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.green.shade100,
                            child: Icon(
                              Icons.person_add,
                              color: Colors.green.shade700,
                            ),
                          ),
                          title: const Text('Convite de Finanças'),
                          subtitle: const Text('Clique para aceitar ou recusar'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.close, color: Colors.red),
                                onPressed: () async {
                                  Navigator.pop(context);
                                  await _respondToInvite(
                                    invite.id,
                                    ShareStatus.declined,
                                  );
                                },
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.check,
                                  color: Colors.green,
                                  size: 28,
                                ),
                                onPressed: () async {
                                  Navigator.pop(context);
                                  await _respondToInvite(
                                    invite.id,
                                    ShareStatus.accepted,
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _deleteAccount() async {
    final passwordController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir conta'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Apaga bancos, transações, convites e o login. Essa ação não pode ser desfeita.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Senha'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    final password = passwordController.text;
    passwordController.dispose();
    if (confirmed != true) return;
    if (password.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe a senha para excluir a conta.')),
      );
      return;
    }

    try {
      await AuthService.instance.deleteAccount(password);
      await PurchaseService.logout();
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
    } catch (error) {
      if (!mounted) return;
      final signedOut = AuthService.instance.currentUser == null;
      if (signedOut) {
        Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            signedOut
                ? 'A conta foi excluída, mas parte dos dados não pôde ser apagada.'
                : 'Erro ao excluir a conta: $error',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _openSuggestion() async {
    final controller = TextEditingController();
    final message = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Sugestão'),
          content: TextField(
            controller: controller,
            autofocus: true,
            minLines: 3,
            maxLines: 6,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Conte o que podemos melhorar',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, controller.text.trim()),
              child: const Text('Enviar'),
            ),
          ],
        );
      },
    );
    controller.dispose();
    if (!mounted || message == null || message.isEmpty) return;

    try {
      await SuggestionRepository().send(message);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sugestão enviada. Obrigado!')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível enviar a sugestão: $error')),
      );
    }
  }

  Future<void> _logout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar Saída'),
        content: const Text('Deseja realmente sair da sua conta?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sair', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (shouldLogout != true) return;

    try {
      await AuthService.instance.logout();
      await PurchaseService.logout();
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao fazer logout: $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '+Financeiro',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
            ),
          if (!PurchaseService.isPremium)
            IconButton(
              icon: const Icon(
                Icons.workspace_premium,
                color: Colors.amberAccent,
              ),
              onPressed: () async {
                await showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (context) => const PaywallScreen(),
                );
                if (mounted) setState(() {});
              },
            ),
          _InviteButton(
            hasPending: _pendingInvites.isNotEmpty,
            onPressed: _showInvites,
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.account_circle, color: Colors.white),
            onSelected: (value) {
              if (value == 'logout') {
                _logout();
              } else if (value == 'delete') {
                _deleteAccount();
              } else if (value == 'share') {
                Navigator.pushNamed(context, '/sharing');
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem<String>(
                value: 'share',
                child: Row(
                  children: [
                    Icon(Icons.family_restroom, color: Colors.green),
                    SizedBox(width: 8),
                    Text('Compartilhar Acesso'),
                  ],
                ),
              ),
              PopupMenuDivider(),
              PopupMenuItem<String>(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_forever, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Excluir conta'),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.exit_to_app, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Sair'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_errorMessage != null) {
      return _ErrorState(
        title: NeonConfig.isConfigured
            ? 'Erro ao Carregar Dados'
            : 'Configuração Necessária',
        message: _errorMessage!,
        onRetry: () {
          setState(() => _errorMessage = null);
          _loadData();
        },
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Card(
            elevation: 5,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Olá, $_firstName',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Saldo Total',
                        style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                      ),
                      Text(
                        formatCurrency(_totalBalance),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: ListView.builder(
              itemCount: _banksList.length,
              itemBuilder: (context, index) {
                final bank = _banksList[index];
                final isShared =
                    bank.userId != AuthService.instance.currentUser?.id;
                return _BankTile(
                  bank: bank,
                  isShared: isShared,
                  onAddTransaction: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => TransactionFormScreen(
                          onSave: (transaction) async {
                            await _addTransaction(bank.id, transaction);
                            if (!mounted) return;
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Transação adicionada ao banco ${bank.name}',
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    );
                  },
                  onOpenStatement: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => StatementScreen(
                          bank: bank,
                          transactions: List<Transaction>.from(bank.transactions),
                        ),
                      ),
                    );
                    if (mounted) _loadData();
                  },
                  onDelete: isShared
                      ? null
                      : () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => DeleteBankScreen(
                                bank: bank,
                                onBankDeleted: _removeBank,
                              ),
                            ),
                          );
                        },
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            BankFormScreen(onBankAdded: _addBank),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add, color: Colors.white),
                  label: const Text(
                    'Adicionar Banco',
                    style: TextStyle(color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => StatementScreen(
                          bank: null,
                          transactions: List<Transaction>.from(_allTransactions),
                        ),
                      ),
                    );
                    if (mounted) _loadData();
                  },
                  icon: const Icon(Icons.bar_chart, color: Colors.white),
                  label: const Text(
                    'Relatórios',
                    style: TextStyle(color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueGrey,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _openSuggestion,
              style: TextButton.styleFrom(
                foregroundColor: Colors.grey.shade500,
                visualDensity: VisualDensity.compact,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                minimumSize: Size.zero,
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              ),
              child: const Text(
                'Sugestão',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InviteButton extends StatelessWidget {
  final bool hasPending;
  final VoidCallback onPressed;

  const _InviteButton({required this.hasPending, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        IconButton(
          icon: Icon(
            hasPending ? Icons.notifications_active : Icons.notifications_none,
            color: hasPending ? Colors.amber : Colors.white,
          ),
          onPressed: onPressed,
        ),
        if (hasPending)
          Positioned(
            right: 8,
            top: 8,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(6),
              ),
              constraints: const BoxConstraints(minWidth: 12, minHeight: 12),
            ),
          ),
      ],
    );
  }
}

class _BankTile extends StatelessWidget {
  final Bank bank;
  final bool isShared;
  final VoidCallback onAddTransaction;
  final VoidCallback onOpenStatement;
  final VoidCallback? onDelete;

  const _BankTile({
    required this.bank,
    required this.isShared,
    required this.onAddTransaction,
    required this.onOpenStatement,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final accent = isShared
        ? Colors.orange.shade800
        : (bank.isPhysical ? AppColors.primary : Colors.blue);
    return Card(
      elevation: 3,
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
        leading: CircleAvatar(
          radius: 25,
          backgroundColor: accent.withValues(alpha: 0.12),
          child: Icon(
            isShared
                ? Icons.groups
                : (bank.isPhysical
                      ? Icons.money_outlined
                      : Icons.attach_money_outlined),
            color: accent,
          ),
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                bank.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isShared)
              Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Text(
                  'Compartilhado',
                  style: TextStyle(fontSize: 10, color: Colors.orange.shade800),
                ),
              ),
          ],
        ),
        subtitle: Text(
          'Saldo: ${formatCurrency(bank.currentBalance)}',
          style: TextStyle(color: Colors.grey[700]),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              onPressed: onAddTransaction,
              icon: const Icon(Icons.add_circle_outline, color: AppColors.primary),
              tooltip: 'Adicionar Transação',
            ),
            IconButton(
              onPressed: onOpenStatement,
              icon: const Icon(Icons.list_alt, color: Colors.blueGrey),
              tooltip: 'Ver Transações',
            ),
            if (onDelete != null)
              IconButton(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                tooltip: 'Deletar Banco',
              ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({
    required this.title,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: onRetry,
              child: const Text('Tentar Novamente'),
            ),
          ],
        ),
      ),
    );
  }
}
