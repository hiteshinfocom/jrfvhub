import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:http/http.dart' as http;

import '../../services/auth_service.dart';

class QrLoginScreen extends StatefulWidget {
  const QrLoginScreen({super.key});

  @override
  State<QrLoginScreen> createState() => _QrLoginScreenState();
}

class _QrLoginScreenState extends State<QrLoginScreen> {
  static const String apiUrl =
      'https://dcr.jupiterrollforming.com/api/public';

  final MobileScannerController controller =
      MobileScannerController();

  bool scanned = false;
  bool pairing = false;

  Future<void> pairDevice(String qrToken) async {
    if (pairing) return;

    setState(() {
      pairing = true;
      scanned = true;
    });

    try {
      // Existing mobile login JWT
      final authToken = await AuthService.getToken();

      if (authToken == null || authToken.isEmpty) {
        throw Exception('Please login again. Mobile token not found.');
      }

      final response = await http
          .post(
            Uri.parse('$apiUrl/web/qr/pair'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $authToken',
            },
            body: jsonEncode({
              'token': qrToken,
            }),
          )
          .timeout(const Duration(seconds: 20));

      debugPrint('PAIR STATUS: ${response.statusCode}');
      debugPrint('PAIR RESPONSE: ${response.body}');

      if (response.body.trim().isEmpty) {
        throw Exception('Server returned an empty response.');
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        throw Exception('Invalid server response.');
      }

      if (response.statusCode != 200 ||
          decoded['success'] != true) {
        throw Exception(
          decoded['message']?.toString() ??
              'QR pairing failed. HTTP ${response.statusCode}',
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.green,
          content: Text(
            decoded['message']?.toString() ??
                'Web device paired successfully.',
          ),
        ),
      );

      await Future.delayed(const Duration(milliseconds: 800));

      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      debugPrint('PAIR ERROR: $e');

      if (!mounted) return;

      setState(() {
        scanned = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red,
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );

      try {
        await controller.start();
      } catch (cameraError) {
        debugPrint('CAMERA RESTART ERROR: $cameraError');
      }
    } finally {
      if (mounted) {
        setState(() {
          pairing = false;
        });
      }
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Scan Web QR'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: controller,
            onDetect: (capture) async {
              if (scanned || pairing) return;

              final barcode = capture.barcodes.first;
              final token = barcode.rawValue;

              if (token == null || token.isEmpty) return;

              await controller.stop();
              await pairDevice(token);
            },
          ),

          Center(
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Stack(
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    child: _corner(
                      top: true,
                      left: true,
                    ),
                  ),
                  Positioned(
                    top: 0,
                    right: 0,
                    child: _corner(
                      top: true,
                      right: true,
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    child: _corner(
                      bottom: true,
                      left: true,
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: _corner(
                      bottom: true,
                      right: true,
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (pairing)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(
                      color: Colors.white,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Pairing Web Device...',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          const Positioned(
            bottom: 120,
            left: 0,
            right: 0,
            child: Text(
              'Scan QR Code from JRF VHub Web',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _corner({
    bool top = false,
    bool bottom = false,
    bool left = false,
    bool right = false,
  }) {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        border: Border(
          top: top
              ? const BorderSide(color: Colors.green, width: 5)
              : BorderSide.none,
          bottom: bottom
              ? const BorderSide(color: Colors.green, width: 5)
              : BorderSide.none,
          left: left
              ? const BorderSide(color: Colors.green, width: 5)
              : BorderSide.none,
          right: right
              ? const BorderSide(color: Colors.green, width: 5)
              : BorderSide.none,
        ),
      ),
    );
  }
}
