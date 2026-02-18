import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/api_client.dart';
import '../../core/constants.dart';
import '../../models/transaction.dart';
import '../../providers/payment_provider.dart';
import '../../shared/utils/formatters.dart';
import '../../shared/utils/validators.dart';
import '../../shared/widgets/error_snackbar.dart';
import '../../shared/widgets/loading_overlay.dart';

class PayNowScreen extends ConsumerStatefulWidget {
  const PayNowScreen({super.key});

  @override
  ConsumerState<PayNowScreen> createState() => _PayNowScreenState();
}

class _PayNowScreenState extends ConsumerState<PayNowScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _recipientController = TextEditingController();
  final _cardNumberController = TextEditingController();
  final _expiryController = TextEditingController();
  final _cvvController = TextEditingController();
  final _cardHolderController = TextEditingController();

  String _selectedMethod = 'bank';
  bool _isLoading = false;
  Timer? _pollingTimer;

  @override
  void dispose() {
    _amountController.dispose();
    _recipientController.dispose();
    _cardNumberController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    _cardHolderController.dispose();
    _pollingTimer?.cancel();
    super.dispose();
  }

  bool get _isFormValid {
    final amount = double.tryParse(_amountController.text);
    if (amount == null || amount < 1 || amount > 999999) return false;
    if (_recipientController.text.trim().length < 2) return false;
    if (_selectedMethod == 'visa') {
      if (_cardNumberController.text.replaceAll(' ', '').length < 13) return false;
      if (_expiryController.text.length < 5) return false;
      if (_cvvController.text.length < 3) return false;
    }
    return true;
  }

  Future<void> _showConfirmSheet() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.parse(_amountController.text);
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Text('Payment Summary',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            _summaryRow('Amount', formatKes(amount)),
            _summaryRow('Recipient', _recipientController.text),
            _summaryRow('Method', _selectedMethod.toUpperCase()),
            const Divider(height: 32),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Confirm Payment'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

    if (confirmed == true) _processPayment();
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Future<void> _processPayment() async {
    setState(() => _isLoading = true);

    try {
      // SECURITY: card data stays client-side — only a mock token is sent
      String? cardToken;
      if (_selectedMethod == 'visa') {
        cardToken = 'tok_demo_${_cardNumberController.text.replaceAll(' ', '').substring(_cardNumberController.text.replaceAll(' ', '').length - 4)}';
      }

      final result = await ref.read(paymentProvider.notifier).initiatePayment(
            amount: double.parse(_amountController.text),
            recipient: _recipientController.text.trim(),
            method: _selectedMethod,
            cardToken: cardToken,
          );

      final txnId = result['transaction_id'] as String;

      if (_selectedMethod == 'pesapal' && result['redirect_url'] != null) {
        if (mounted) {
          context.push('/pay/webview', extra: {
            'url': result['redirect_url'],
            'transactionId': txnId,
          });
        }
      } else if (_selectedMethod == 'bank') {
        // Trigger the mock bank transfer
        try {
          await ApiClient.instance.dio.post(
            '/mock/bank-transfer',
            queryParameters: {'transaction_id': txnId},
          );
          if (mounted) {
            context.push('/pay/success', extra: {'transactionId': txnId});
          }
        } catch (e) {
          if (mounted) showErrorSnackBar(context, getErrorMessage(e));
        }
      } else {
        // Visa — start polling
        _startStatusPolling(txnId);
      }
    } catch (e) {
      if (mounted) showErrorSnackBar(context, getErrorMessage(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _startStatusPolling(String transactionId) {
    int retries = 0;
    _pollingTimer = Timer.periodic(
      const Duration(seconds: AppConstants.pollingIntervalSeconds),
      (timer) async {
        try {
          final status =
              await ref.read(paymentProvider.notifier).pollStatus(transactionId);

          if (status != 'PENDING' && status != 'PROCESSING') {
            timer.cancel();
            if (mounted) {
              if (status == 'COMPLETED') {
                context.push('/pay/success',
                    extra: {'transactionId': transactionId});
              } else {
                showErrorSnackBar(context, 'Payment failed: $status');
              }
            }
          }

          if (++retries >= AppConstants.maxPollingRetries) {
            timer.cancel();
            if (mounted) {
              showErrorSnackBar(
                  context, 'Payment timeout — check your transaction history');
            }
          }
        } catch (_) {
          // Continue polling on network errors
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Make a Payment')),
      body: LoadingOverlay(
        isLoading: _isLoading,
        message: 'Processing payment...',
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            onChanged: () => setState(() {}),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Amount
                const Text('Amount',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 16)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  validator: validateAmount,
                  decoration: const InputDecoration(
                    prefixText: 'KES ',
                    hintText: '0.00',
                  ),
                ),
                const SizedBox(height: 20),

                // Recipient
                const Text('Recipient',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 16)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _recipientController,
                  validator: validateRecipient,
                  decoration: const InputDecoration(
                    hintText: 'Merchant name or phone number',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
                const SizedBox(height: 24),

                // Payment Method
                const Text('Payment Method',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 16)),
                const SizedBox(height: 12),
                _buildMethodCard(
                  'pesapal',
                  'Pesapal',
                  'Pay via Pesapal checkout',
                  Icons.account_balance_wallet,
                  Colors.orange,
                ),
                const SizedBox(height: 8),
                _buildMethodCard(
                  'visa',
                  'Visa / Mastercard',
                  'Pay with debit/credit card',
                  Icons.credit_card,
                  Colors.blue,
                ),
                const SizedBox(height: 8),
                _buildMethodCard(
                  'bank',
                  'Bank Transfer',
                  'Direct bank transfer',
                  Icons.account_balance,
                  Colors.green,
                ),

                // Card input (shown only when Visa selected)
                if (_selectedMethod == 'visa') ...[
                  const SizedBox(height: 20),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Card Details',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          // SECURITY: card data stays client-side
                          Text(
                            'Card details are tokenized on-device. Your server never sees your card number.',
                            style: TextStyle(
                                fontSize: 11, color: Colors.grey.shade600),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _cardNumberController,
                            keyboardType: TextInputType.number,
                            validator: validateCardNumber,
                            onChanged: (v) {
                              final formatted = formatCardNumber(v);
                              if (formatted != v) {
                                _cardNumberController.value = TextEditingValue(
                                  text: formatted,
                                  selection: TextSelection.collapsed(
                                      offset: formatted.length),
                                );
                              }
                            },
                            decoration: InputDecoration(
                              labelText: 'Card Number',
                              hintText: '4111 1111 1111 1111',
                              suffixIcon: Icon(
                                _cardNumberController.text.startsWith('4')
                                    ? Icons.credit_card
                                    : Icons.credit_card,
                                color: _cardNumberController.text.startsWith('4')
                                    ? Colors.blue
                                    : Colors.orange,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _expiryController,
                                  keyboardType: TextInputType.datetime,
                                  validator: validateExpiry,
                                  decoration: const InputDecoration(
                                    labelText: 'Expiry',
                                    hintText: 'MM/YY',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextFormField(
                                  controller: _cvvController,
                                  keyboardType: TextInputType.number,
                                  obscureText: true,
                                  validator: validateCvv,
                                  decoration: const InputDecoration(
                                    labelText: 'CVV',
                                    hintText: '123',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _cardHolderController,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'Cardholder Name',
                              hintText: 'John Doe',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 32),

                // Pay button
                ElevatedButton(
                  onPressed:
                      (_isLoading || !_isFormValid) ? null : _showConfirmSheet,
                  child: const Text('Pay Now'),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMethodCard(
    String value,
    String title,
    String subtitle,
    IconData icon,
    Color color,
  ) {
    final isSelected = _selectedMethod == value;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected ? color : Colors.grey.shade300,
          width: isSelected ? 2 : 1,
        ),
      ),
      child: ListTile(
        onTap: () => setState(() => _selectedMethod = value),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: Radio<String>(
          value: value,
          groupValue: _selectedMethod,
          onChanged: (v) => setState(() => _selectedMethod = v!),
        ),
      ),
    );
  }
}
