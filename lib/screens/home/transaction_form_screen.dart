import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mais_financeiro/models/transaction.dart';
import 'package:mais_financeiro/money.dart';
import 'package:mais_financeiro/services/auth_service.dart';
import 'package:mais_financeiro/theme/app_theme.dart';
import 'package:mais_financeiro/widgets/currency_input.dart';

class TransactionFormScreen extends StatefulWidget {
  final Future<void> Function(Transaction transaction) onSave;
  final Transaction? transactionToEdit;

  const TransactionFormScreen({
    super.key,
    required this.onSave,
    this.transactionToEdit,
  });

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _descriptionController;
  late final TextEditingController _amountController;
  late bool _isIncome;
  bool _isSaving = false;

  bool get _isEditing => widget.transactionToEdit != null;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    final existing = widget.transactionToEdit;
    _descriptionController = TextEditingController(
      text: existing?.description ?? '',
    );
    _amountController = TextEditingController(
      text: existing == null ? '' : formatCurrency(existing.amount.abs()),
    );
    _isIncome = existing?.isIncome ?? true;
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      final user = AuthService.instance.currentUser;
      if (user == null) throw Exception('Usuário não logado');

      final magnitude = parseCurrency(_amountController.text);
      final amount = _isIncome ? magnitude : -magnitude;
      final existing = widget.transactionToEdit;
      final transaction = existing != null
          ? existing.copyWith(
              description: _descriptionController.text.trim(),
              amount: amount,
              isIncome: _isIncome,
            )
          : Transaction(
              description: _descriptionController.text.trim(),
              amount: amount,
              isIncome: _isIncome,
              bankId: '',
              userId: user.id,
            );

      await widget.onSave(transaction);
      if (!mounted) return;
      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro: $error'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final expenseColor = Colors.red.shade700;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Editar Transação' : 'Adicionar Transação',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment<bool>(
                      value: true,
                      label: Text('Entrada'),
                      icon: Icon(Icons.arrow_downward),
                    ),
                    ButtonSegment<bool>(
                      value: false,
                      label: Text('Saída'),
                      icon: Icon(Icons.arrow_upward),
                    ),
                  ],
                  selected: {_isIncome},
                  onSelectionChanged: (selection) {
                    setState(() => _isIncome = selection.first);
                  },
                  style: SegmentedButton.styleFrom(
                    backgroundColor: Colors.white,
                    selectedBackgroundColor: _isIncome
                        ? AppColors.primary
                        : expenseColor,
                    selectedForegroundColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _descriptionController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Descrição',
                    prefixIcon: Icon(Icons.description_outlined),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(12)),
                    ),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Insira uma descrição'
                      : null,
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [CurrencyInputFormatter()],
                  decoration: const InputDecoration(
                    labelText: 'Valor',
                    prefixIcon: Icon(Icons.monetization_on_outlined),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(12)),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Insira um valor';
                    if (parseCurrency(value) <= 0) {
                      return 'Valor deve ser maior que zero';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 40),
                ElevatedButton(
                  onPressed: _isSaving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isSaving
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                          _isEditing ? 'Salvar Alterações' : 'Salvar Transação',
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.white,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
