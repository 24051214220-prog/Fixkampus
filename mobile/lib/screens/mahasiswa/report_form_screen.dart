import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/facility.dart';
import '../../models/room.dart';
import '../../providers/report_provider.dart';
import '../../widgets/google_top_loading_bar.dart';
import '../shared/image_crop_screen.dart';

class ReportFormScreen extends StatefulWidget {
  final Room room;
  final List<Facility> facilities;
  final int? preselectedFacilityId;

  const ReportFormScreen({
    super.key,
    required this.room,
    required this.facilities,
    this.preselectedFacilityId,
  });

  @override
  State<ReportFormScreen> createState() => _ReportFormScreenState();
}

class _ReportFormScreenState extends State<ReportFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descCtrl = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  int? _selectedFacilityId;
  String _priority = 'medium';
  Uint8List? _photoBytes;
  String _photoFilename = 'report.jpg';

  @override
  void initState() {
    super.initState();
    if (widget.preselectedFacilityId != null &&
        widget.facilities.any((f) => f.id == widget.preselectedFacilityId)) {
      _selectedFacilityId = widget.preselectedFacilityId;
    } else if (widget.facilities.isNotEmpty) {
      _selectedFacilityId = widget.facilities.first.id;
    }
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1280,
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _photoBytes = bytes;
        _photoFilename = file.name;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengambil foto: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _cropCurrentPhoto() async {
    if (_photoBytes == null) return;
    final croppedBytes = await Navigator.of(context).push<Uint8List>(
      MaterialPageRoute(
        builder: (_) => ImageCropScreen(imageBytes: _photoBytes!),
      ),
    );
    if (croppedBytes != null && mounted) {
      setState(() {
        _photoBytes = croppedBytes;
        _photoFilename = 'report_crop.png';
      });
    }
  }

  void _showPhotoPickerSheet() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.camera_alt_outlined, color: AppColors.primary),
              title: const Text('Ambil Foto dari Kamera'),
              onTap: () {
                Navigator.of(ctx).pop();
                _pickPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: Icon(Icons.photo_library_outlined, color: AppColors.primary),
              title: const Text('Pilih dari Galeri'),
              onTap: () {
                Navigator.of(ctx).pop();
                _pickPhoto(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_selectedFacilityId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Pilih fasilitas yang rusak terlebih dahulu.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    if (_photoBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Foto bukti kerusakan wajib dilampirkan.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final provider = context.read<ReportProvider>();
    final created = await provider.submitReport(
      facilityId: _selectedFacilityId!,
      description: _descCtrl.text,
      priority: _priority,
      photoBytes: _photoBytes!,
      photoFilename: _photoFilename,
    );

    if (!mounted) return;

    if (created == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.actionError ?? 'Gagal mengirim laporan.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    await provider.fetchReports();
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Laporan berhasil dikirim.'),
        backgroundColor: AppColors.success,
      ),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final isSubmitting = context.watch<ReportProvider>().isSubmitting;
    final room = widget.room;
    final facilities = widget.facilities;

    return Scaffold(
      appBar: AppBar(title: const Text('Form Laporan')),
      body: Column(
        children: [
          GoogleTopLoadingBar(isLoading: isSubmitting),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: AppTheme.cardDecoration(
                        color: AppColors.verifiedBg,
                        borderColor: AppColors.primaryLight.withAlpha(80),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.meeting_room_outlined, color: AppColors.primary),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(room.name, style: AppTypography.h3),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text('Lokasi: ${room.displayLabel}', style: AppTypography.body),
                          if (room.qrCode.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text('QR Ruangan: ${room.qrCode}', style: AppTypography.caption),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text('Pilih Barang / Fasilitas di Ruangan *', style: AppTypography.h3),
                    const SizedBox(height: 8),
                    if (facilities.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: AppTheme.cardDecoration(
                          color: AppColors.reopenedBg,
                          borderColor: AppColors.danger.withAlpha(90),
                        ),
                        child: Text(
                          'Belum ada fasilitas aktif terdaftar di ruangan ini. Hubungi Admin untuk menambahkan fasilitas.',
                          style: AppTypography.body,
                        ),
                      )
                    else
                      DropdownButtonFormField<int>(
                        initialValue: _selectedFacilityId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Fasilitas yang Rusak',
                          prefixIcon: Icon(Icons.devices_other_outlined),
                        ),
                        items: facilities
                            .map(
                              (f) => DropdownMenuItem<int>(
                                value: f.id,
                                child: Text('${f.name} (${f.category})'),
                              ),
                            )
                            .toList(),
                        onChanged: isSubmitting
                            ? null
                            : (val) => setState(() => _selectedFacilityId = val),
                        validator: (val) => val == null ? 'Pilih fasilitas yang rusak' : null,
                      ),
                    const SizedBox(height: 16),
                    Text('Foto Kerusakan *', style: AppTypography.h3),
                    const SizedBox(height: 8),
                    if (_photoBytes != null) ...[
                      Container(
                        height: 200,
                        decoration: AppTheme.cardDecoration(),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.memory(_photoBytes!, fit: BoxFit.cover),
                            Positioned(
                              right: 10,
                              bottom: 10,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ElevatedButton.icon(
                                    onPressed: isSubmitting ? null : _cropCurrentPhoto,
                                    style: ElevatedButton.styleFrom(
                                      minimumSize: const Size(0, 36),
                                      padding: const EdgeInsets.symmetric(horizontal: 12),
                                    ),
                                    icon: const Icon(Icons.crop_rounded, size: 16),
                                    label: const Text('Crop'),
                                  ),
                                  const SizedBox(width: 8),
                                  ElevatedButton.icon(
                                    onPressed: isSubmitting ? null : _showPhotoPickerSheet,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.black87,
                                      minimumSize: const Size(0, 36),
                                      padding: const EdgeInsets.symmetric(horizontal: 12),
                                    ),
                                    icon: const Icon(Icons.refresh_rounded, size: 16),
                                    label: const Text('Ganti'),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: AppTheme.cardDecoration(),
                        child: Column(
                          children: [
                            Icon(Icons.add_a_photo_outlined,
                                size: 36, color: AppColors.primary),
                            const SizedBox(height: 8),
                            Text('Unggah Foto Bukti Kerusakan',
                                style: AppTypography.h3),
                            const SizedBox(height: 4),
                            Text(
                              'Pilih dari kamera atau galeri, lalu opsional crop sebelum kirim.',
                              style: AppTypography.caption,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: isSubmitting
                                        ? null
                                        : () => _pickPhoto(ImageSource.camera),
                                    icon: const Icon(Icons.camera_alt_outlined, size: 18),
                                    label: const Text('Kamera'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: isSubmitting
                                        ? null
                                        : () => _pickPhoto(ImageSource.gallery),
                                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                                    label: const Text('Galeri'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),
                    Text('Deskripsi Kerusakan *', style: AppTypography.h3),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _descCtrl,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText: 'Jelaskan kondisi kerusakan secara spesifik (min. 5 karakter)...',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().length < 5) {
                          return 'Deskripsi kerusakan minimal 5 karakter';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    Text('Prioritas & Target SLA', style: AppTypography.h3),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _PriorityChoiceChip(
                          label: 'Low (72j)',
                          selected: _priority == 'low',
                          onSelected: () => setState(() => _priority = 'low'),
                        ),
                        const SizedBox(width: 8),
                        _PriorityChoiceChip(
                          label: 'Medium (48j)',
                          selected: _priority == 'medium',
                          onSelected: () => setState(() => _priority = 'medium'),
                        ),
                        const SizedBox(width: 8),
                        _PriorityChoiceChip(
                          label: 'High (24j)',
                          selected: _priority == 'high',
                          onSelected: () => setState(() => _priority = 'high'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: (isSubmitting || facilities.isEmpty) ? null : _submit,
                      child: Text(isSubmitting ? 'Mengirim Laporan...' : 'Kirim Laporan'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PriorityChoiceChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onSelected;

  const _PriorityChoiceChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: ChoiceChip(
        label: SizedBox(
          width: double.infinity,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.textPrimary,
            ),
          ),
        ),
        selected: selected,
        selectedColor: AppColors.brandBlue,
        backgroundColor: AppColors.surface,
        side: BorderSide(color: selected ? AppColors.brandBlue : AppColors.border),
        showCheckmark: false,
        onSelected: (_) => onSelected(),
      ),
    );
  }
}
