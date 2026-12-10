import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../config/api_config.dart';
import '../core/app_theme.dart';
import '../models/user.dart';
import '../providers/auth_provider.dart';
import '../screens/shared/image_crop_screen.dart';

class ProfileAvatarPicker extends StatelessWidget {
  final User? user;

  const ProfileAvatarPicker({super.key, required this.user});

  Future<void> _pickAndUpload(BuildContext context, ImageSource source) async {
    final picker = ImagePicker();
    try {
      final file = await picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1024,
      );
      if (file == null || !context.mounted) return;
      final origBytes = await file.readAsBytes();
      if (!context.mounted) return;

      final croppedBytes = await Navigator.of(context).push<Uint8List>(
        MaterialPageRoute(
          builder: (_) => ImageCropScreen(imageBytes: origBytes),
        ),
      );
      if (!context.mounted) return;

      final uploadBytes = croppedBytes ?? origBytes;
      final filename = croppedBytes != null ? 'avatar.png' : file.name;
      final auth = context.read<AuthProvider>();
      final ok = await auth.uploadAvatar(bytes: uploadBytes, filename: filename);
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Foto profil berhasil diperbarui.'
                : (auth.errorMessage ?? 'Gagal mengunggah foto profil.'),
          ),
          backgroundColor: ok ? AppColors.success : AppColors.danger,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memilih foto: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  void _showPickerSheet(BuildContext context) {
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
                _pickAndUpload(context, ImageSource.camera);
              },
            ),
            ListTile(
              leading: Icon(Icons.photo_library_outlined, color: AppColors.primary),
              title: const Text('Pilih Foto dari Galeri'),
              onTap: () {
                Navigator.of(ctx).pop();
                _pickAndUpload(context, ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<AuthProvider>().isLoading;
    final avatarUrl = ApiConfig.storageUrl(user?.avatarPath);

    return GestureDetector(
      onTap: isLoading ? null : () => _showPickerSheet(context),
      child: Stack(
        alignment: Alignment.bottomRight,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.verifiedBg,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.primary.withAlpha(80),
                width: 2,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            alignment: Alignment.center,
            child: avatarUrl != null
                ? Image.network(
                    avatarUrl,
                    width: 80,
                    height: 80,
                    cacheWidth: 240,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Text(
                      user?.initials ?? 'FK',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  )
                : Text(
                    user?.initials ?? 'FK',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
          ),
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: isLoading
                ? const Padding(
                    padding: EdgeInsets.all(6),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 14),
          ),
        ],
      ),
    );
  }
}
