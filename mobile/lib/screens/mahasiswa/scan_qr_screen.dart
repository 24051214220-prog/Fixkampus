import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../providers/facility_provider.dart';
import '../../widgets/google_top_loading_bar.dart';
import 'report_form_screen.dart';

class ScanQrScreen extends StatefulWidget {
  const ScanQrScreen({super.key});

  @override
  State<ScanQrScreen> createState() => _ScanQrScreenState();
}

class _ScanQrScreenState extends State<ScanQrScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: const [BarcodeFormat.qrCode],
  );

  bool _isProcessing = false;
  String? _errorBanner;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleQrCode(String rawValue) async {
    final code = rawValue.trim();
    if (code.isEmpty || _isProcessing) return;

    setState(() {
      _isProcessing = true;
      _errorBanner = null;
    });

    final facilityProvider = context.read<FacilityProvider>();
    final result = await facilityProvider.scanRoomQr(code);

    if (!mounted) return;

    if (result != null) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ReportFormScreen(
            room: result.room,
            facilities: result.facilities,
            preselectedFacilityId: result.preselectedFacilityId,
          ),
        ),
      );
      return;
    }

    setState(() {
      _errorBanner = facilityProvider.errorMessage ?? 'QR Code ruangan tidak dikenali.';
    });

    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) {
      setState(() {
        _isProcessing = false;
        _errorBanner = null;
      });
    }
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    final rawValue = capture.barcodes
        .map((b) => b.rawValue?.trim())
        .whereType<String>()
        .firstWhere((v) => v.isNotEmpty, orElse: () => '');
    if (rawValue.isNotEmpty) {
      await _handleQrCode(rawValue);
    }
  }

  Future<void> _openManualQrDialog() async {
    final formKey = GlobalKey<FormState>();
    final qrCtrl = TextEditingController();

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Input Kode QR Ruangan'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: qrCtrl,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              labelText: 'Kode QR Ruangan',
              hintText: 'Contoh: FIX-SI-A100101',
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Kode QR wajib diisi';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: const Size(110, 42)),
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(ctx).pop(true);
              }
            },
            child: const Text('Cek QR'),
          ),
        ],
      ),
    );

    final code = qrCtrl.text;
    qrCtrl.dispose();

    if (submitted == true && mounted) {
      await _handleQrCode(code);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: AppColors.brandBlue,
        foregroundColor: Colors.white,
        title: const Text(
          'Scan QR Ruangan',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        actions: [
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: _controller,
            builder: (_, state, __) {
              final torchOn = state.torchState == TorchState.on;
              return IconButton(
                onPressed: () => _controller.toggleTorch(),
                tooltip: 'Flash',
                icon: Icon(torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded),
              );
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (_, error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.videocam_off_rounded,
                      color: Colors.white70,
                      size: 48,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Kamera tidak tersedia: ${error.errorDetails?.message ?? error.errorCode.name}',
                      style: const TextStyle(color: Colors.white),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _openManualQrDialog,
                      style: ElevatedButton.styleFrom(minimumSize: const Size(200, 44)),
                      icon: const Icon(Icons.keyboard_alt_outlined),
                      label: const Text('Input Kode QR Manual'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: Align(
              alignment: Alignment.topCenter,
              child: GoogleTopLoadingBar(
                isLoading: _isProcessing,
                backgroundColor: Colors.white24,
              ),
            ),
          ),
          IgnorePointer(
            child: Center(
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: _errorBanner != null ? AppColors.danger : AppColors.accent,
                    width: 3,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 36,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_errorBanner != null)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.danger,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _errorBanner!,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                      textAlign: TextAlign.center,
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    _isProcessing
                        ? 'Memuat daftar fasilitas ruangan...'
                        : 'Arahkan kamera ke QR Code ruangan kelas',
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: _isProcessing ? null : _openManualQrDialog,
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.black54,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  ),
                  icon: const Icon(Icons.keyboard_alt_outlined, size: 18),
                  label: const Text('Atau ketik Kode QR Ruangan manual'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
