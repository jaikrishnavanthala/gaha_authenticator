import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:base32/base32.dart';
import '../viewmodels/main_view_model.dart';
import '../data/google_migration_model.dart';

class QRScannerScreen extends StatefulWidget {
  const QRScannerScreen({super.key});
  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen> {
  late MobileScannerController controller;
  bool _hasPermission = false;
  bool _isScanned = false;

  @override
  void initState() {
    super.initState();
    controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      returnImage: false,
      torchEnabled: false,
    );
    _checkPermission();
  }

  Future<void> _checkPermission() async {
    final status = await Permission.camera.request();
    setState(() => _hasPermission = status.isGranted);
  }

  void _handleBarcode(BarcodeCapture capture) {
    if (_isScanned) return;

    for (final barcode in capture.barcodes) {
      final String? code = barcode.rawValue;
      if (code == null) continue;

      // --- 1. PROPRIETARY PROTOCOL CHECK (GAHA://) ---
      if (code.startsWith("gaha://")) {
        setState(() => _isScanned = true);

        // Convert proprietary protocol back to standard format for internal parsing
        // Example: gaha://totp/... -> otpauth://totp/...
        final internalCode = code.replaceFirst("gaha://", "otpauth://");
        _processNormalQR(internalCode);
        break;
      }
      // --- 2. REJECT STANDARD CODES ---
      else if (code.startsWith("otpauth://")) {
        // Show error but don't stop scanning permanently (just reset flag after delay)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Security Alert: Standard QR Codes are NOT allowed."),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 2),
          ),
        );
        // Allow re-scanning after 2 seconds
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) setState(() => _isScanned = false);
        });
        return;
      }
      // --- 3. MIGRATION (Optional: You can keep or remove this) ---
      else if (code.startsWith("otpauth-migration://")) {
        // Decide if you want to allow Google Migration for corporate accounts
        // For now, I'll keep it disabled/restricted based on your strict requirement.
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Security Alert: External migrations blocked."),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 2),
          ),
        );
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) setState(() => _isScanned = false);
        });
        return;
      }
    }
  }

  void _processNormalQR(String url) {
    try {
      final uri = Uri.parse(url);
      final secret = uri.queryParameters['secret'] ?? '';
      final issuer =
          uri.queryParameters['issuer'] ??
          'Acknowledgement Hub'; // Default to Company

      // Clean up path logic to handle "totp/Label:Account"
      String name = uri.path.replaceAll('/', '');
      if (name.contains(':')) name = name.split(':')[1];

      if (secret.isNotEmpty) {
        Provider.of<MainViewModel>(context, listen: false).addAccount(
          issuer,
          name.isNotEmpty ? name : "Corporate Account",
          secret,
        );

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Secure Account Added!"),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      setState(() => _isScanned = false);
    }
  }

  // NOTE: Kept _processGoogleMigration code just in case, but it's not called in strict mode.
  void _processGoogleMigration(String url) {
    // ... (Existing logic, currently unused due to strict check above) ...
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 2. The Camera View
          if (_hasPermission)
            MobileScanner(
              controller: controller,
              onDetect: _handleBarcode,
              overlayBuilder: (context, constraints) {
                return Container(
                  decoration: ShapeDecoration(
                    shape: QrScannerOverlayShape(
                      borderColor: const Color(0xFF6A0572), // GAHA Purple
                      borderRadius: 10,
                      borderLength: 30,
                      borderWidth: 10,
                      cutOutSize: 300,
                    ),
                  ),
                );
              },
            )
          else
            const Center(child: CircularProgressIndicator()),

          // 3. Top AppBar Controls (Back & Flashlight)
          Positioned(
            top: 40,
            left: 20,
            right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CircleAvatar(
                  backgroundColor: Colors.black54,
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                CircleAvatar(
                  backgroundColor: Colors.black54,
                  child: IconButton(
                    // FIX: Listen to the controller itself
                    icon: ValueListenableBuilder(
                      valueListenable: controller,
                      builder: (context, state, child) {
                        switch (state.torchState) {
                          case TorchState.off:
                            return const Icon(
                              Icons.flash_off,
                              color: Colors.grey,
                            );
                          case TorchState.on:
                            return const Icon(
                              Icons.flash_on,
                              color: Colors.yellow,
                            );
                          default:
                            return const Icon(
                              Icons.flash_off,
                              color: Colors.grey,
                            );
                        }
                      },
                    ),
                    onPressed: () => controller.toggleTorch(),
                  ),
                ),
              ],
            ),
          ),

          // 4. Instructions Text
          const Positioned(
            bottom: 80,
            left: 0,
            right: 0,
            child: Text(
              "Scan Secure QR Code",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
                shadows: [Shadow(blurRadius: 10, color: Colors.black)],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// 5. Helper Class to Draw the Overlay (The "Cutout")
class QrScannerOverlayShape extends ShapeBorder {
  final Color borderColor;
  final double borderWidth;
  final Color overlayColor;
  final double borderRadius;
  final double borderLength;
  final double cutOutSize;

  const QrScannerOverlayShape({
    this.borderColor = Colors.red,
    this.borderWidth = 10.0,
    this.overlayColor = const Color.fromRGBO(0, 0, 0, 80),
    this.borderRadius = 0,
    this.borderLength = 40,
    this.cutOutSize = 250,
  });

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addPath(getOuterPath(rect), Offset.zero);
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    Path getLeftTopPath(Rect rect) {
      return Path()
        ..moveTo(rect.left, rect.bottom)
        ..lineTo(rect.left, rect.top)
        ..lineTo(rect.right, rect.top);
    }

    return Path()
      ..addRect(rect)
      ..addRect(
        Rect.fromCenter(
          center: rect.center,
          width: cutOutSize,
          height: cutOutSize,
        ),
      );
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final width = rect.width;
    final height = rect.height;
    final borderOffset = borderWidth / 2;
    final _cutOutSize = cutOutSize;
    final _borderLength = borderLength;
    final _borderRadius = borderRadius;

    final backgroundPaint = Paint()
      ..color = overlayColor
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;

    final cutOutRect = Rect.fromCenter(
      center: rect.center,
      width: _cutOutSize,
      height: _cutOutSize,
    );

    canvas.saveLayer(rect, backgroundPaint);
    canvas.drawRect(rect, backgroundPaint);

    // Draw the cutout
    canvas.drawRect(cutOutRect, Paint()..blendMode = BlendMode.clear);
    canvas.restore();

    // Draw the corners
    final path = Path()
      ..moveTo(cutOutRect.left, cutOutRect.top + _borderLength)
      ..lineTo(cutOutRect.left, cutOutRect.top + _borderRadius)
      ..quadraticBezierTo(
        cutOutRect.left,
        cutOutRect.top,
        cutOutRect.left + _borderRadius,
        cutOutRect.top,
      )
      ..lineTo(cutOutRect.left + _borderLength, cutOutRect.top)
      ..moveTo(cutOutRect.right, cutOutRect.top + _borderLength)
      ..lineTo(cutOutRect.right, cutOutRect.top + _borderRadius)
      ..quadraticBezierTo(
        cutOutRect.right,
        cutOutRect.top,
        cutOutRect.right - _borderRadius,
        cutOutRect.top,
      )
      ..lineTo(cutOutRect.right - _borderLength, cutOutRect.top)
      ..moveTo(cutOutRect.right, cutOutRect.bottom - _borderLength)
      ..lineTo(cutOutRect.right, cutOutRect.bottom - _borderRadius)
      ..quadraticBezierTo(
        cutOutRect.right,
        cutOutRect.bottom,
        cutOutRect.right - _borderRadius,
        cutOutRect.bottom,
      )
      ..lineTo(cutOutRect.right - _borderLength, cutOutRect.bottom)
      ..moveTo(cutOutRect.left, cutOutRect.bottom - _borderLength)
      ..lineTo(cutOutRect.left, cutOutRect.bottom - _borderRadius)
      ..quadraticBezierTo(
        cutOutRect.left,
        cutOutRect.bottom,
        cutOutRect.left + _borderRadius,
        cutOutRect.bottom,
      )
      ..lineTo(cutOutRect.left + _borderLength, cutOutRect.bottom);

    canvas.drawPath(path, borderPaint);
  }

  @override
  ShapeBorder scale(double t) {
    return QrScannerOverlayShape(
      borderColor: borderColor,
      borderWidth: borderWidth,
      overlayColor: overlayColor,
      cutOutSize: cutOutSize,
    );
  }
}
