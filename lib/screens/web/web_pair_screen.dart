import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:pretty_qr_code/pretty_qr_code.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'web_dashboard_screen.dart';

class WebPairScreen extends StatefulWidget {
  const WebPairScreen({super.key});

  @override
  State<WebPairScreen> createState() => _WebPairScreenState();
}

class _WebPairScreenState extends State<WebPairScreen> {
  static const String apiUrl =
      'https://dcr.jupiterrollforming.com/api/public';

  String qrToken = '';
  String message = 'Generating secure QR code...';

  bool loading = true;
  bool checking = false;

  Timer? pollTimer;

  @override
  void initState() {
    super.initState();
    generateQr();
  }

  Map<String, dynamic> _decodeResponse(String body) {
    if (body.trim().isEmpty) {
      throw Exception('Server returned an empty response.');
    }

    final decoded = jsonDecode(body);

    if (decoded is! Map<String, dynamic>) {
      throw Exception('Invalid server response.');
    }

    return decoded;
  }

  Future<void> generateQr() async {
    pollTimer?.cancel();

    if (!mounted) return;

    setState(() {
      loading = true;
      qrToken = '';
      message = 'Generating secure QR code...';
    });

    try {
      final response = await http
          .post(
            Uri.parse('$apiUrl/web/qr/generate'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 20));

      final result = _decodeResponse(response.body);

      if (response.statusCode != 200 ||
          result['success'] != true) {
        throw Exception(
          result['message']?.toString() ??
              'QR generation failed. HTTP ${response.statusCode}',
        );
      }

      final data = result['data'];

      if (data is! Map<String, dynamic>) {
        throw Exception('QR data not received from server.');
      }

      final token = data['token']?.toString() ?? '';

      if (token.isEmpty) {
        throw Exception('QR token not received.');
      }

      if (!mounted) return;

      setState(() {
        qrToken = token;
        loading = false;
        message = 'Open JRF VHub Mobile App and scan this QR.';
      });

      pollTimer = Timer.periodic(
        const Duration(seconds: 2),
        (_) => checkStatus(),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loading = false;
        message = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> checkStatus() async {
    if (checking || qrToken.isEmpty || !mounted) return;

    checking = true;

    try {
      final uri = Uri.parse(
        '$apiUrl/web/qr/status',
      ).replace(
        queryParameters: {'token': qrToken},
      );

      final response = await http
          .get(
            uri,
            headers: {'Accept': 'application/json'},
          )
          .timeout(const Duration(seconds: 15));

      final result = _decodeResponse(response.body);

      if (response.statusCode != 200 ||
          result['success'] != true) {
        debugPrint('QR STATUS: ${response.body}');
        return;
      }

      final data = result['data'];

      if (data is! Map<String, dynamic>) return;

      final status = data['status']?.toString() ?? '';

      if (status == 'pending') {
        if (mounted) {
          setState(() {
            message = 'Waiting for mobile approval...';
          });
        }
      } else if (status == 'expired') {
        pollTimer?.cancel();

        if (mounted) {
          setState(() {
            message = 'QR expired. Generating a new QR...';
          });
        }

        await generateQr();
        return;
      } else if (status == 'paired') {
        final sessionToken =
            data['session_token']?.toString() ?? '';

        if (sessionToken.isEmpty) {
          debugPrint('Paired response did not contain session token.');
          return;
        }

        pollTimer?.cancel();

        await completeLogin(data, sessionToken);
      } else if (status == 'completed') {
        pollTimer?.cancel();

        if (mounted) {
          setState(() {
            qrToken = '';
            message = 'QR already used. Please generate a new QR.';
          });
        }
      }
    } catch (e) {
      debugPrint('QR STATUS ERROR: $e');
    } finally {
      checking = false;
    }
  }

  Future<void> completeLogin(
    Map<String, dynamic> data,
    String sessionToken,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('token', sessionToken);
    await prefs.setBool('logged_in', true);

    await prefs.setString(
      'vendorid',
      data['vendorid']?.toString() ?? '',
    );

    await prefs.setString(
      'partyid',
      data['partyid']?.toString() ?? '',
    );

    await prefs.setString(
      'partycode',
      data['partycode']?.toString() ?? '',
    );

    await prefs.setString(
      'username',
      data['username']?.toString() ?? '',
    );

    await prefs.setString(
      'company_name',
      data['company_name']?.toString() ?? '',
    );

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const WebDashboardScreen(),
      ),
    );
  }

  @override
  void dispose() {
    pollTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Container(
            width: 430,
            constraints: const BoxConstraints(maxWidth: 430),
            padding: const EdgeInsets.all(35),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.07),
                  blurRadius: 25,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.business,
                  size: 48,
                  color: Color(0xFF1769AA),
                ),
                const SizedBox(height: 12),
                const Text(
                  'JRF VHub',
                  style: TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Secure Web Login',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 28),
                Container(
                  width: 250,
                  height: 250,
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: const Color(0xFFE5EAF0),
                    ),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Center(
                    child: loading
                        ? const CircularProgressIndicator()
                        : qrToken.isNotEmpty
                            ? PrettyQrView.data(data: qrToken)
                            : const Icon(
                                Icons.qr_code,
                                size: 100,
                                color: Colors.grey,
                              ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  '1. Open JRF VHub on your mobile.\n'
                  '2. Select Scan Web QR.\n'
                  '3. Scan the QR displayed above.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    height: 1.8,
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(height: 22),
                TextButton.icon(
                  onPressed: loading ? null : generateQr,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Refresh QR Code'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
