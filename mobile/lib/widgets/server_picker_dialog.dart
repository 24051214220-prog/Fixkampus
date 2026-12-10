import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../core/app_theme.dart';

Future<bool> showServerPickerDialog(BuildContext context) async {
  String selectedUrl = ApiConfig.baseUrl;
  bool isTesting = false;
  String? testStatus;
  bool? testOk;

  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) {
        Future<void> openServerEditor({ServerPreset? preset}) async {
          final isNew = preset == null;
          final currentTitle = preset != null ? ApiConfig.presetLabel(preset) : '';
          final currentSub = preset != null ? ApiConfig.presetSubtitle(preset) : '';
          final labelCtrl = TextEditingController(text: currentTitle);
          final subtitleCtrl = TextEditingController(text: currentSub);
          final urlCtrl = TextEditingController(
            text: preset != null ? ApiConfig.presetUrl(preset) : 'https://',
          );
          final formKey = GlobalKey<FormState>();

          final confirmed = await showDialog<bool>(
            context: ctx,
            builder: (dCtx) => AlertDialog(
              title: Text(isNew ? 'Tambah Server Baru' : 'Edit $currentTitle'),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: labelCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Judul Server',
                          hintText: 'Contoh: Tencent Cloud VPS',
                          prefixIcon: Icon(Icons.label_outline_rounded),
                        ),
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Judul server wajib diisi' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: subtitleCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Subjudul / Keterangan',
                          hintText: 'Contoh: Server online 24/7 (hosting)',
                          prefixIcon: Icon(Icons.short_text_rounded),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Subjudul server wajib diisi'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: urlCtrl,
                        keyboardType: TextInputType.url,
                        decoration: InputDecoration(
                          labelText: 'Alamat IP / URL Server',
                          hintText: preset?.defaultUrl ?? 'http://129.226.82.190/api',
                          prefixIcon: const Icon(Icons.link_rounded),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'URL server wajib diisi';
                          }
                          if (!val.trim().startsWith('http://') &&
                              !val.trim().startsWith('https://')) {
                            return 'Harus diawali http:// atau https://';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dCtx).pop(false),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(minimumSize: const Size(100, 42)),
                  onPressed: () {
                    if (formKey.currentState!.validate()) {
                      Navigator.of(dCtx).pop(true);
                    }
                  },
                  child: const Text('Simpan'),
                ),
              ],
            ),
          );

          final newLabel = labelCtrl.text;
          final newSubtitle = subtitleCtrl.text;
          final newUrl = urlCtrl.text;
          labelCtrl.dispose();
          subtitleCtrl.dispose();
          urlCtrl.dispose();

          if (confirmed == true) {
            if (isNew) {
              await ApiConfig.addCustomServer(newLabel, newSubtitle, newUrl);
            } else if (preset.isCustom) {
              await ApiConfig.updateCustomServer(preset.id, newLabel, newSubtitle, newUrl);
            } else {
              await ApiConfig.saveBuiltInPreset(
                preset.id,
                label: newLabel,
                subtitle: newSubtitle,
                rawUrl: newUrl,
              );
            }
            setModalState(() {
              selectedUrl = ApiConfig.normalizeUrl(newUrl);
              testStatus = null;
            });
          }
        }

        Future<void> testServer() async {
          final target = ApiConfig.normalizeUrl(selectedUrl);
          final targetLabel = ApiConfig.labelForUrl(target);
          final origin = target.endsWith('/api')
              ? target.substring(0, target.length - 4)
              : target;
          setModalState(() {
            isTesting = true;
            testStatus = 'Menguji koneksi ke $targetLabel...';
            testOk = null;
          });
          try {
            final res = await http
                .get(Uri.parse('$origin/up'))
                .timeout(const Duration(seconds: 5));
            setModalState(() {
              isTesting = false;
              testOk = res.statusCode >= 200 && res.statusCode < 400;
              testStatus = testOk!
                  ? 'Terhubung ke $targetLabel (${res.statusCode} OK)'
                  : '$targetLabel merespons HTTP ${res.statusCode}';
            });
          } catch (_) {
            setModalState(() {
              isTesting = false;
              testOk = false;
              testStatus = 'Tidak dapat terhubung ke $targetLabel';
            });
          }
        }

        final servers = ApiConfig.allServers;

        return Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.dns_rounded, color: AppColors.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text('Pilih Server API', style: AppTypography.h2),
                    ),
                    TextButton.icon(
                      onPressed: () => openServerEditor(),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Tambah'),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                Text(
                  'Ketuk server untuk memilih, atau tekan ikon pensil untuk mengubah IP / URL.',
                  style: AppTypography.caption,
                ),
                const SizedBox(height: 12),
                ...servers.map((preset) {
                  final url = ApiConfig.presetUrl(preset);
                  final active = ApiConfig.normalizeUrl(selectedUrl) == url;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      onTap: () {
                        setModalState(() {
                          selectedUrl = url;
                          testStatus = null;
                        });
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(12, 12, 6, 12),
                        decoration: AppTheme.cardDecoration(
                          color: active ? AppColors.primarySoftBg : AppColors.surface,
                          borderColor: active ? AppColors.primary : AppColors.border,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              active
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_off_rounded,
                              color: active ? AppColors.primary : AppColors.textSecondary,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          ApiConfig.presetLabel(preset),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTypography.h3.copyWith(fontSize: 14.5),
                                        ),
                                      ),
                                      if (preset.tag != null) ...[
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: preset.tag == 'Default'
                                                ? AppColors.brandBlue
                                                : AppColors.pendingBg,
                                            borderRadius: BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            preset.tag!,
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                              color: preset.tag == 'Default'
                                                  ? Colors.white
                                                  : AppColors.pendingFg,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    ApiConfig.presetSubtitle(preset),
                                    style: AppTypography.caption.copyWith(fontSize: 11.5),
                                  ),
                                ],
                              ),
                            ),
                            if (preset.isEditable)
                              IconButton(
                                tooltip: 'Edit Server',
                                onPressed: () => openServerEditor(preset: preset),
                                icon: Icon(
                                  Icons.edit_outlined,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                              ),
                            if (preset.isCustom)
                              IconButton(
                                tooltip: 'Hapus',
                                onPressed: () async {
                                  await ApiConfig.deleteCustomServer(preset.id);
                                  setModalState(() {
                                    if (active) {
                                      selectedUrl = ApiConfig.presetUrl(
                                          ApiConfig.builtInPresets.first);
                                    }
                                  });
                                },
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  color: AppColors.danger,
                                  size: 20,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                if (testStatus != null) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: testOk == true
                          ? AppColors.confirmedBg
                          : testOk == false
                              ? AppColors.reopenedBg
                              : AppColors.verifiedBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      testStatus!,
                      style: AppTypography.caption.copyWith(
                        color: testOk == true
                            ? AppColors.success
                            : testOk == false
                                ? AppColors.danger
                                : AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: isTesting ? null : testServer,
                        child: isTesting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('Tes Koneksi'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          await ApiConfig.setBaseUrl(selectedUrl);
                          if (ctx.mounted) Navigator.of(ctx).pop(true);
                        },
                        child: const Text('Simpan Server'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ),
  );

  return saved == true;
}
