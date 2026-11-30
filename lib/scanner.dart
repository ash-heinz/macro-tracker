import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class BarcodeCamera extends StatefulWidget {
  const BarcodeCamera({super.key});
  @override
  State<BarcodeCamera> createState() => _CameraState();
}
class _CameraState extends State<BarcodeCamera> {
  bool finished = false;
  void finish(String code) {
    if (finished || !mounted) return;
    finished = true;
    Navigator.pop(context, code);
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Scan barcode')),
    body: SafeArea(child: Column(children: [
      Expanded(child: MobileScanner(onDetect: (capture) {
        for (final item in capture.barcodes) {
          final value = item.rawValue;
          if (value != null && RegExp(r'^(?:\d{8}|\d{12,14})$').hasMatch(value)) {
            finish(value);
            return;
          }
        }
      }, errorBuilder: (context, error) => const Center(child: Padding(padding: EdgeInsets.all(24),
        child: Text('Camera unavailable. You can enter the barcode below.'))))),
      Padding(padding: const EdgeInsets.all(16), child: Column(children: [
        const Text('Center the package barcode in the camera view.'),
        TextButton(onPressed: () => finish(''), child: const Text('Enter number instead')),
      ])),
    ])),
  );
}
