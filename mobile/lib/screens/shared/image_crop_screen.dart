import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../core/app_theme.dart';

class ImageCropScreen extends StatefulWidget {
  final Uint8List imageBytes;

  const ImageCropScreen({super.key, required this.imageBytes});

  @override
  State<ImageCropScreen> createState() => _ImageCropScreenState();
}

class _ImageCropScreenState extends State<ImageCropScreen> {
  final GlobalKey _cropKey = GlobalKey();
  final TransformationController _transformCtrl = TransformationController();

  double _aspectRatio = 4 / 3;
  int _quarterTurns = 0;
  bool _isSaving = false;

  @override
  void dispose() {
    _transformCtrl.dispose();
    super.dispose();
  }

  void _resetTransform() {
    _transformCtrl.value = Matrix4.identity();
  }

  Future<void> _saveCroppedImage() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    try {
      final boundary =
          _cropKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        if (mounted) Navigator.of(context).pop<Uint8List>(widget.imageBytes);
        return;
      }

      final image = await boundary.toImage(pixelRatio: 1.5);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        if (mounted) Navigator.of(context).pop<Uint8List>(widget.imageBytes);
        return;
      }

      final bytes = byteData.buffer.asUint8List();
      if (mounted) {
        Navigator.of(context).pop<Uint8List>(bytes);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memotong foto. Menggunakan foto asli.'),
            backgroundColor: AppColors.warning,
          ),
        );
        Navigator.of(context).pop<Uint8List>(widget.imageBytes);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        title: const Text(
          'Potong Foto Kerusakan',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        actions: [
          IconButton(
            tooltip: 'Putar 90°',
            onPressed: _isSaving
                ? null
                : () {
                    setState(() {
                      _quarterTurns = (_quarterTurns + 1) % 4;
                      _resetTransform();
                    });
                  },
            icon: const Icon(Icons.rotate_right_rounded),
          ),
          IconButton(
            tooltip: 'Reset Posisi',
            onPressed: _isSaving ? null : _resetTransform,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              'Cubit (zoom) dan geser foto untuk memfokuskan area kerusakan',
              style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 12.5),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: AspectRatio(
                  aspectRatio: _aspectRatio,
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white, width: 2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: RepaintBoundary(
                      key: _cropKey,
                      child: Container(
                        color: Colors.black,
                        child: InteractiveViewer(
                          transformationController: _transformCtrl,
                          minScale: 1.0,
                          maxScale: 5.0,
                          boundaryMargin: const EdgeInsets.all(120),
                          child: Center(
                            child: RotatedBox(
                              quarterTurns: _quarterTurns,
                              child: Image.memory(
                                widget.imageBytes,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(
              16,
              14,
              16,
              MediaQuery.of(context).padding.bottom + 16,
            ),
            decoration: const BoxDecoration(
              color: Color(0xFF1E293B),
              borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _RatioChip(
                      label: '1 : 1',
                      selected: (_aspectRatio - 1.0).abs() < 0.01,
                      onTap: () => setState(() {
                        _aspectRatio = 1.0;
                        _resetTransform();
                      }),
                    ),
                    const SizedBox(width: 10),
                    _RatioChip(
                      label: '4 : 3',
                      selected: (_aspectRatio - 4 / 3).abs() < 0.01,
                      onTap: () => setState(() {
                        _aspectRatio = 4 / 3;
                        _resetTransform();
                      }),
                    ),
                    const SizedBox(width: 10),
                    _RatioChip(
                      label: '16 : 9',
                      selected: (_aspectRatio - 16 / 9).abs() < 0.01,
                      onTap: () => setState(() {
                        _aspectRatio = 16 / 9;
                        _resetTransform();
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFF64748B)),
                        ),
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _isSaving ? null : _saveCroppedImage,
                        icon: _isSaving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.crop_rounded, size: 18),
                        label: const Text('Gunakan Foto'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RatioChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _RatioChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: selected ? Colors.white : const Color(0xFFCBD5E1),
        ),
      ),
      selected: selected,
      selectedColor: AppColors.primary,
      backgroundColor: const Color(0xFF0F172A),
      side: BorderSide(color: selected ? AppColors.primaryLight : const Color(0xFF475569)),
      showCheckmark: false,
      onSelected: (_) => onTap(),
    );
  }
}
