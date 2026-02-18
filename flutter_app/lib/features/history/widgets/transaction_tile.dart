import 'package:flutter/material.dart';
import '../../../models/transaction.dart';
import '../../../shared/utils/formatters.dart';
import 'status_badge.dart';

class TransactionTile extends StatelessWidget {
  final Transaction transaction;
  final VoidCallback? onTap;

  const TransactionTile({
    super.key,
    required this.transaction,
    this.onTap,
  });

  IconData get _methodIcon {
    switch (transaction.paymentMethod) {
      case PaymentMethod.pesapal:
        return Icons.account_balance_wallet;
      case PaymentMethod.visa:
        return Icons.credit_card;
      case PaymentMethod.bank:
        return Icons.account_balance;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(_methodIcon,
              color: Theme.of(context).colorScheme.primary),
        ),
        title: Text(
          formatKes(transaction.amountKes),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${transaction.recipient} · ${formatDate(transaction.createdAt)}',
          style: const TextStyle(fontSize: 12),
          overflow: TextOverflow.ellipsis,
        ),
        trailing: StatusBadge(status: transaction.status),
      ),
    );
  }
}
