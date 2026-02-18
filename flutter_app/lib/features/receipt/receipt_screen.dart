import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../models/transaction.dart';
import '../../providers/transaction_provider.dart';
import '../../shared/utils/formatters.dart';

class ReceiptScreen extends ConsumerWidget {
  final String transactionId;

  const ReceiptScreen({super.key, required this.transactionId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txnState = ref.watch(transactionProvider);
    final matches =
        txnState.items.where((t) => t.id == transactionId).toList();

    if (matches.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Receipt')),
        body: const Center(child: Text('Transaction not found')),
      );
    }

    final txn = matches.first;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment Receipt'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () => _sharePdf(txn),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Logo
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.check_circle,
                      size: 40, color: Colors.green.shade600),
                ),
                const SizedBox(height: 16),
                const Text('Pesapal Demo',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                const Text('Payment Receipt',
                    style: TextStyle(color: Colors.grey)),
                const Divider(height: 32),

                _receiptRow('Amount', formatKes(txn.amountKes)),
                _receiptRow('Recipient', txn.recipient),
                _receiptRow('Method', txn.methodLabel),
                _receiptRow('Status', txn.statusLabel),
                _receiptRow('Date', formatDateLong(txn.createdAt)),
                if (txn.bankReference != null)
                  _receiptRow('Reference', txn.bankReference!),
                _receiptRow('Transaction ID', txn.id),

                const Divider(height: 32),
                Text(
                  'Farsight Africa Group',
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16),
        child: ElevatedButton.icon(
          onPressed: () => _sharePdf(txn),
          icon: const Icon(Icons.download),
          label: const Text('Download PDF'),
        ),
      ),
    );
  }

  Widget _receiptRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(label,
                style: const TextStyle(color: Colors.grey, fontSize: 13)),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    fontWeight: FontWeight.w500, fontSize: 13)),
          ),
        ],
      ),
    );
  }

  Future<void> _sharePdf(Transaction txn) async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Text('Pesapal Demo',
                  style: pw.TextStyle(
                      fontSize: 24, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 4),
              pw.Text('Payment Receipt',
                  style: const pw.TextStyle(fontSize: 14)),
              pw.Divider(),
              pw.SizedBox(height: 20),
              _pdfRow('Amount', formatKes(txn.amountKes)),
              _pdfRow('Recipient', txn.recipient),
              _pdfRow('Payment Method', txn.methodLabel),
              _pdfRow('Status', txn.statusLabel),
              _pdfRow('Date', formatDateLong(txn.createdAt)),
              if (txn.bankReference != null)
                _pdfRow('Bank Reference', txn.bankReference!),
              _pdfRow('Transaction ID', txn.id),
              pw.SizedBox(height: 30),
              pw.Divider(),
              pw.SizedBox(height: 10),
              pw.Text('Farsight Africa Group',
                  style: const pw.TextStyle(
                      color: PdfColors.grey, fontSize: 10)),
              pw.Text('Demo Application',
                  style: const pw.TextStyle(
                      color: PdfColors.grey, fontSize: 10)),
            ],
          );
        },
      ),
    );

    await Printing.sharePdf(
      bytes: await doc.save(),
      filename: 'receipt_${txn.id.substring(0, 8)}.pdf',
    );
  }

  pw.Widget _pdfRow(String key, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Row(
        children: [
          pw.SizedBox(
            width: 140,
            child: pw.Text(key,
                style: const pw.TextStyle(color: PdfColors.grey)),
          ),
          pw.Expanded(
            child: pw.Text(value,
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
