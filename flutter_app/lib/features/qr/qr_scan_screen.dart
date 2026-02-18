import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class QrScanScreen extends StatefulWidget {
  const QrScanScreen({super.key});

  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen> {
  final MobileScannerController _cameraController = MobileScannerController();
  bool _hasScanned = false;

  @override
  void dispose() {
    _cameraController.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_hasScanned) return;

    final barcode = capture.barcodes.firstOrNull;
    if (barcode?.rawValue == null) return;

    final data = barcode!.rawValue!;
    _hasScanned = true;
    _cameraController.stop();

    // Parse QR data: pesapal-demo://amount/recipient
    if (data.startsWith('pesapal-demo://')) {
      final parts = data.replaceFirst('pesapal-demo://', '').split('/');
      if (parts.length >= 2) {
        final amount = parts[0];
        final recipient = parts.sublist(1).join('/');

        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Payment QR Code'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Amount: KES $amount'),
                Text('Recipient: $recipient'),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  setState(() => _hasScanned = false);
                  _cameraController.start();
                },
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  // Navigate to pay screen — amount and recipient could be
                  // passed via extra but for simplicity, user fills the form
                  context.push('/pay');
                },
                child: const Text('Pay'),
              ),
            ],
          ),
        );
        return;
      }
    }

    // Unrecognized QR code
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Scanned: $data')),
    );
    setState(() => _hasScanned = false);
    _cameraController.start();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan QR Code'),
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _cameraController,
            onDetect: _onDetect,
          ),
          // Overlay with scanning frame
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(
                  color: Theme.of(context).colorScheme.primary,
                  width: 3,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          // Bottom instruction
          Positioned(
            bottom: 48,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Text(
                  'Point your camera at a QR code',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
