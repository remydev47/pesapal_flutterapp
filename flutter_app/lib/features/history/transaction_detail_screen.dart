import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../models/transaction.dart';
import '../../providers/transaction_provider.dart';
import '../../shared/utils/formatters.dart';
import 'widgets/status_badge.dart';

class TransactionDetailScreen extends ConsumerWidget {
  final String transactionId;

  const TransactionDetailScreen({super.key, required this.transactionId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txnState = ref.watch(transactionProvider);
    final transaction = txnState.items
        .where((t) => t.id == transactionId)
        .toList();

    if (transaction.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Transaction')),
        body: const Center(child: Text('Transaction not found')),
      );
    }

    final txn = transaction.first;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction Details'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Amount & Status card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Text(
                      formatKes(txn.amountKes),
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    StatusBadge(status: txn.status),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Details card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _detailRow('Recipient', txn.recipient),
                    _detailRow('Method', txn.methodLabel),
                    _detailRow('Date', formatDateLong(txn.createdAt)),
                    if (txn.pesapalOrderId != null)
                      _detailRow('Pesapal Order', txn.pesapalOrderId!),
                    if (txn.bankReference != null)
                      _detailRow('Bank Reference', txn.bankReference!),
                    if (txn.failureReason != null)
                      _detailRow('Reason', txn.failureReason!,
                          valueColor: Colors.red),
                    const Divider(),
                    _detailRow('Transaction ID', transactionId,
                        trailing: IconButton(
                          icon: const Icon(Icons.copy, size: 18),
                          onPressed: () {
                            Clipboard.setData(
                                ClipboardData(text: transactionId));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Copied!')),
                            );
                          },
                        )),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Actions
            if (txn.status == TransactionStatus.completed)
              ElevatedButton.icon(
                onPressed: () =>
                    context.push('/receipt/$transactionId'),
                icon: const Icon(Icons.receipt_long),
                label: const Text('Download Receipt'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value,
      {Color? valueColor, Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label,
                style: const TextStyle(color: Colors.grey, fontSize: 13)),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: valueColor,
                fontSize: 13,
              ),
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }
}
