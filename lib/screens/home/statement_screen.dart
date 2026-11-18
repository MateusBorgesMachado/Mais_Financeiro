import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:mais_financeiro/models/bank.dart';
import 'package:mais_financeiro/models/transaction.dart';
import 'package:mais_financeiro/money.dart';
import 'package:mais_financeiro/repositories/bank_repository.dart';
import 'package:mais_financeiro/screens/home/transaction_form_screen.dart';
import 'package:mais_financeiro/services/auth_service.dart';
import 'package:mais_financeiro/theme/app_theme.dart';

class StatementScreen extends StatefulWidget {
  final Bank? bank;
  final List<Transaction> transactions;

  const StatementScreen({
    super.key,
    required this.bank,
    required this.transactions,
  });

  @override
  State<StatementScreen> createState() => _StatementScreenState();
}

class _StatementScreenState extends State<StatementScreen> {
  final BankRepository _banks = BankRepository();
  final Map<String, String> _bankNames = {};
  final Map<String, String> _authorNames = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    widget.transactions.sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _loadLabels();
  }

  Future<void> _loadLabels() async {
    try {
      final banks = await _banks.getBanks();
      final currentUserId = AuthService.instance.currentUser?.id;
      final authors = <String, String>{};
      for (final userId in widget.transactions.map((item) => item.userId).toSet()) {
        authors[userId] = userId == currentUserId ? 'Você' : 'Parceiro(a)';
      }
      if (!mounted) return;
      setState(() {
        _bankNames.addAll({for (final bank in banks) bank.id: bank.name});
        _authorNames.addAll(authors);
        _isLoading = false;
      });
    } catch (error) {
      debugPrint('Erro ao carregar extrato: $error');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _confirmDelete(Transaction transaction) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir Transação'),
        content: Text("Tem certeza que deseja apagar '${transaction.description}'?"),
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
    if (confirmed != true || !mounted) return;

    setState(() => _isLoading = true);
    try {
      await _banks.deleteTransaction(transaction.id);
      if (!mounted) return;
      setState(() {
        widget.transactions.remove(transaction);
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transação removida com sucesso!')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao excluir: $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _edit(Transaction transaction) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TransactionFormScreen(
          transactionToEdit: transaction,
          onSave: (updated) async {
            await _banks.updateTransaction(updated);
            if (!mounted) return;
            setState(() {
              final index = widget.transactions.indexWhere(
                (item) => item.id == transaction.id,
              );
              if (index != -1) {
                widget.transactions[index] = updated;
                widget.transactions.sort(
                  (a, b) => b.occurredAt.compareTo(a.occurredAt),
                );
              }
            });
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bankName = widget.bank?.name;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            const Text('Extrato', style: TextStyle(fontWeight: FontWeight.bold)),
            if (bankName != null)
              Text(bankName, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : widget.transactions.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.receipt_long, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'Nenhuma transação encontrada.',
                    style: TextStyle(color: Colors.grey[600], fontSize: 16),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              itemCount: widget.transactions.length,
              itemBuilder: (context, index) {
                final transaction = widget.transactions[index];
                final isIncome = transaction.isIncome;
                final bankLabel = _bankNames[transaction.bankId] ?? 'Banco';
                final author = _authorNames[transaction.userId] ?? 'Desconhecido';
                return Card(
                  elevation: 2,
                  margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _edit(transaction),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: isIncome
                                ? Colors.green.shade50
                                : Colors.red.shade50,
                            child: Icon(
                              isIncome
                                  ? Icons.arrow_downward
                                  : Icons.arrow_upward,
                              color: isIncome
                                  ? Colors.green.shade700
                                  : Colors.red.shade700,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  transaction.description,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "${DateFormat('dd/MM • HH:mm').format(transaction.occurredAt)} • $author • $bankLabel",
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${isIncome ? '+' : '-'} ${formatCurrency(transaction.amount.abs())}',
                                style: TextStyle(
                                  color: isIncome
                                      ? AppColors.primary
                                      : Colors.red.shade700,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 4),
                              InkWell(
                                onTap: () => _confirmDelete(transaction),
                                child: Icon(
                                  Icons.delete_outline,
                                  color: Colors.grey[400],
                                  size: 20,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
