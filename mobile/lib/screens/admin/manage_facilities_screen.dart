import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/app_theme.dart';
import '../../core/qr_file_saver.dart';
import '../../models/facility.dart';
import '../../models/room.dart';
import '../../providers/facility_provider.dart';
import '../../widgets/app_state_views.dart';
import '../../widgets/google_top_loading_bar.dart';

class ManageFacilitiesScreen extends StatefulWidget {
  const ManageFacilitiesScreen({super.key});

  @override
  State<ManageFacilitiesScreen> createState() => _ManageFacilitiesScreenState();
}

class _ManageFacilitiesScreenState extends State<ManageFacilitiesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedFloor = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _showQrPreviewDialog({
    required String title,
    required String qrCode,
    required String subtitle,
  }) async {
    final qrBoundaryKey = GlobalKey();
    bool isSaving = false;
    String? saveFeedback;
    bool saveOk = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          Future<void> saveQrPng() async {
            if (isSaving) return;
            setDialogState(() {
              isSaving = true;
              saveFeedback = null;
            });
            try {
              final boundary =
                  qrBoundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
              if (boundary == null) return;

              final img = await boundary.toImage(pixelRatio: 2.0);
              final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
              if (byteData == null) return;

              final bytes = byteData.buffer.asUint8List();
              final safeCode = qrCode.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
              final fileName = 'FixKampus_QR_$safeCode.png';
              final savedPath = await saveQrPngFile(bytes, fileName);

              if (ctx.mounted) {
                setDialogState(() {
                  saveOk = true;
                  saveFeedback = 'Tersimpan di $savedPath';
                });
              }
            } catch (e) {
              if (ctx.mounted) {
                setDialogState(() {
                  saveOk = false;
                  saveFeedback = 'Gagal menyimpan: $e';
                });
              }
            } finally {
              if (ctx.mounted) setDialogState(() => isSaving = false);
            }
          }

          return Dialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Icon(Icons.qr_code_2_rounded, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.h2,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Keluar',
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: Icon(Icons.close_rounded, color: AppColors.textPrimary),
                      ),
                    ],
                  ),
                  const Divider(height: 8),
                  const SizedBox(height: 10),
                  RepaintBoundary(
                    key: qrBoundaryKey,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          QrImageView(
                            data: qrCode,
                            version: QrVersions.auto,
                            size: 200,
                          ),
                          const SizedBox(height: 8),
                          SelectableText(
                            qrCode,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.brandBlue,
                            ),
                          ),
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF475569),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    style: AppTypography.caption,
                    textAlign: TextAlign.center,
                  ),
                  if (saveFeedback != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: saveOk ? AppColors.confirmedBg : AppColors.reopenedBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        saveFeedback!,
                        textAlign: TextAlign.center,
                        style: AppTypography.caption.copyWith(
                          color: saveOk ? AppColors.success : AppColors.danger,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: qrCode));
                            if (ctx.mounted) {
                              setDialogState(() {
                                saveOk = true;
                                saveFeedback = 'Kode QR "$qrCode" disalin.';
                              });
                            }
                          },
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 44),
                          ),
                          icon: const Icon(Icons.copy_rounded, size: 16),
                          label: const Text('Salin Kode'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: isSaving ? null : saveQrPng,
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 44),
                          ),
                          icon: isSaving
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.download_rounded, size: 16),
                          label: const Text('Simpan PNG'),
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
  }

  void _showQrDialog(Facility facility) {
    _showQrPreviewDialog(
      title: facility.name,
      qrCode: facility.qrCode,
      subtitle: facility.roomSummary,
    );
  }

  void _showRoomQrDialog(Room room) {
    final code = room.qrCode.isNotEmpty ? room.qrCode : 'FIX-SI-${room.id}';
    _showQrPreviewDialog(
      title: room.name,
      qrCode: code,
      subtitle: '${room.displayLabel} • ${room.facilitiesCount} fasilitas',
    );
  }

  String _autoGenerateQrFromRoom(String roomNumber) {
    final slug = roomNumber
        .replaceAll(RegExp(r'room', caseSensitive: false), '')
        .replaceAll(RegExp(r'[^A-Za-z0-9]'), '')
        .toUpperCase();
    return 'FIX-SI-${slug.isNotEmpty ? slug : 'CLASS${DateTime.now().second}'}';
  }

  Future<void> _openFacilityForm({Facility? facility}) async {
    final provider = context.read<FacilityProvider>();
    if (provider.rooms.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tambahkan ruangan terlebih dahulu sebelum menambah fasilitas.'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    final formKey = GlobalKey<FormState>();
    int selectedRoomId = facility?.roomId ?? provider.rooms.first.id;
    final nameCtrl = TextEditingController(text: facility?.name ?? '');
    final catCtrl = TextEditingController(text: facility?.category ?? 'Elektronik');
    final qrCtrl = TextEditingController(text: facility?.qrCode ?? '');
    String status = facility?.status ?? 'active';

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          facility == null ? 'Tambah Fasilitas' : 'Edit Fasilitas',
                          style: AppTypography.h2,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: selectedRoomId,
                    decoration: const InputDecoration(labelText: 'Ruangan'),
                    items: provider.rooms
                        .map(
                          (r) => DropdownMenuItem<int>(
                            value: r.id,
                            child: Text('${r.floor} • ${r.roomNumber}'),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setModalState(() => selectedRoomId = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Nama Fasilitas'),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Nama fasilitas wajib diisi' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: catCtrl,
                    decoration: const InputDecoration(labelText: 'Kategori'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: qrCtrl,
                    decoration: InputDecoration(
                      labelText: 'Kode QR',
                      hintText: facility == null
                          ? 'Kosongkan untuk auto-generate'
                          : 'Contoh: FIX-SI-A100101-AC01',
                    ),
                  ),
                  if (facility != null) ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: status,
                      decoration: const InputDecoration(labelText: 'Status'),
                      items: const [
                        DropdownMenuItem(value: 'active', child: Text('Active')),
                        DropdownMenuItem(value: 'inactive', child: Text('Inactive')),
                      ],
                      onChanged: (val) {
                        if (val != null) setModalState(() => status = val);
                      },
                    ),
                  ],
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: () {
                      if (formKey.currentState!.validate()) {
                        Navigator.of(ctx).pop(true);
                      }
                    },
                    child: const Text('Simpan Fasilitas'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (saved == true && mounted) {
      final ok = await provider.saveFacility(
        id: facility?.id,
        roomId: selectedRoomId,
        name: nameCtrl.text,
        category: catCtrl.text,
        qrCode: qrCtrl.text,
        status: status,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              ok ? 'Fasilitas berhasil disimpan.' : (provider.errorMessage ?? 'Gagal menyimpan.')),
          backgroundColor: ok ? AppColors.success : AppColors.danger,
        ),
      );
    }

    nameCtrl.dispose();
    catCtrl.dispose();
    qrCtrl.dispose();
  }

  Future<void> _openRoomForm({Room? room}) async {
    final provider = context.read<FacilityProvider>();
    final formKey = GlobalKey<FormState>();
    final floorCtrl = TextEditingController(text: room?.floor ?? 'Lantai 1');
    final numCtrl = TextEditingController(text: room?.roomNumber ?? '');
    final nameCtrl = TextEditingController(text: room?.name ?? '');
    final qrCtrl = TextEditingController(text: room?.qrCode ?? '');

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        room == null ? 'Buat Ruangan & QR Baru' : 'Edit Ruangan & QR',
                        style: AppTypography.h2,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tutup',
                      onPressed: () => Navigator.of(ctx).pop(false),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: floorCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Lantai',
                    hintText: 'Contoh: Lantai 1',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Lantai wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: numCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nomor / Kode Ruangan',
                    hintText: 'Contoh: R A10.01.17',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Nomor ruangan wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Ruangan',
                    hintText: 'Contoh: Ruang A10.01.17',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Nama ruangan wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: qrCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    labelText: 'Kode QR Ruangan',
                    hintText: 'Kosongkan untuk auto-generate',
                    suffixIcon: TextButton(
                      onPressed: () {
                        qrCtrl.text = _autoGenerateQrFromRoom(numCtrl.text);
                      },
                      child: const Text('Auto'),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: () {
                    if (formKey.currentState!.validate()) {
                      Navigator.of(ctx).pop(true);
                    }
                  },
                  icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                  label: Text(room == null ? 'Simpan & Tampilkan QR' : 'Simpan Ruangan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final floorInput = floorCtrl.text;
    final roomNumInput = numCtrl.text;
    final nameInput = nameCtrl.text;
    final qrInput = qrCtrl.text;

    floorCtrl.dispose();
    numCtrl.dispose();
    nameCtrl.dispose();
    qrCtrl.dispose();

    if (saved == true && mounted) {
      final finalQr = qrInput.trim().isNotEmpty
          ? qrInput.trim().toUpperCase()
          : _autoGenerateQrFromRoom(roomNumInput);

      final savedRoom = await provider.saveRoom(
        id: room?.id,
        floor: floorInput,
        roomNumber: roomNumInput,
        name: nameInput,
        qrCode: finalQr,
      );
      if (!mounted) return;

      if (savedRoom == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(provider.errorMessage ?? 'Gagal menyimpan ruangan.'),
            backgroundColor: AppColors.danger,
          ),
        );
        return;
      }

      _showRoomQrDialog(savedRoom);
    }
  }

  Future<void> _confirmDelete({
    required String title,
    required String message,
    required Future<bool> Function() onDelete,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              minimumSize: const Size(100, 42),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final ok = await onDelete();
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'Data berhasil dihapus.' : 'Gagal menghapus data.'),
        backgroundColor: ok ? AppColors.success : AppColors.danger,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FacilityProvider>();
    final query = _searchCtrl.text.trim().toLowerCase();

    final floorSet = <String>{};
    final roomById = <int, Room>{};
    for (final r in provider.rooms) {
      roomById[r.id] = r;
      if (r.floor.trim().isNotEmpty) {
        floorSet.add(r.floor.trim());
      }
    }
    final floors = floorSet.toList()..sort();
    final activeFloor = floors.contains(_selectedFloor) ? _selectedFloor : '';

    final filteredRooms = <Room>[];
    for (final r in provider.rooms) {
      if (activeFloor.isNotEmpty && r.floor.trim() != activeFloor) continue;
      if (query.isNotEmpty) {
        final match = r.name.toLowerCase().contains(query) ||
            r.roomNumber.toLowerCase().contains(query) ||
            r.qrCode.toLowerCase().contains(query) ||
            r.floor.toLowerCase().contains(query);
        if (!match) continue;
      }
      filteredRooms.add(r);
    }

    final filteredFacilities = <Facility>[];
    for (final f in provider.facilities) {
      final room = f.room ?? roomById[f.roomId];
      if (activeFloor.isNotEmpty && (room?.floor.trim() ?? '') != activeFloor) {
        continue;
      }
      if (query.isNotEmpty) {
        final match = f.name.toLowerCase().contains(query) ||
            f.category.toLowerCase().contains(query) ||
            f.qrCode.toLowerCase().contains(query) ||
            (room?.name.toLowerCase().contains(query) ?? false) ||
            (room?.roomNumber.toLowerCase().contains(query) ?? false) ||
            (room?.floor.toLowerCase().contains(query) ?? false);
        if (!match) continue;
      }
      filteredFacilities.add(f);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Fasilitas & QR'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          tabs: [
            Tab(text: 'Ruangan & QR (${filteredRooms.length})'),
            Tab(text: 'Fasilitas (${filteredFacilities.length})'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          if (_tabController.index == 0) {
            _openRoomForm();
          } else {
            _openFacilityForm();
          }
        },
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.qr_code_2_rounded),
        label: AnimatedBuilder(
          animation: _tabController,
          builder: (_, __) => Text(
            _tabController.index == 0 ? 'Buat QR Ruangan' : 'Tambah Fasilitas',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ),
      body: Column(
        children: [
          GoogleTopLoadingBar(isLoading: provider.isLoading || provider.isSaving),
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Cari ruangan, kode QR, atau fasilitas...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: query.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() {});
                              },
                              icon: const Icon(Icons.close_rounded, size: 18),
                            )
                          : null,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String>(
                    initialValue: activeFloor,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: '',
                        child: Text('Semua Lantai', overflow: TextOverflow.ellipsis),
                      ),
                      ...floors.map(
                        (fl) => DropdownMenuItem(
                          value: fl,
                          child: Text(fl, overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ],
                    onChanged: (val) => setState(() => _selectedFloor = val ?? ''),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildRoomsTab(provider, filteredRooms),
                _buildFacilitiesTab(provider, filteredFacilities),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFacilitiesTab(
    FacilityProvider provider,
    List<Facility> facilities,
  ) {
    return RefreshIndicator(
      onRefresh: () => provider.fetchAll(),
      child: Builder(
        builder: (_) {
          if (provider.isLoading && provider.facilities.isEmpty) {
            return const LoadingView();
          }
          if (provider.errorMessage != null && provider.facilities.isEmpty) {
            return ErrorStateView(
              message: provider.errorMessage!,
              onRetry: () => provider.fetchAll(),
            );
          }
          if (facilities.isEmpty) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 80),
                EmptyStateView(
                  icon: Icons.devices_other_outlined,
                  title: provider.facilities.isEmpty
                      ? 'Belum ada fasilitas'
                      : 'Fasilitas tidak ditemukan',
                  subtitle: provider.facilities.isEmpty
                      ? 'Tap tombol di bawah untuk menambahkan fasilitas baru.'
                      : 'Ubah kata kunci pencarian atau filter lantai.',
                ),
              ],
            );
          }

          return ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            itemCount: facilities.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, idx) {
              final f = facilities[idx];
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: AppTheme.cardDecoration(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(f.name, style: AppTypography.h3),
                              const SizedBox(height: 2),
                              Text('${f.category} • ${f.roomSummary}', style: AppTypography.caption),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: f.isActive ? AppColors.confirmedBg : AppColors.reopenedBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            f.isActive ? 'active' : 'inactive',
                            style: AppTypography.badge.copyWith(
                              color: f.isActive ? AppColors.confirmedFg : AppColors.reopenedFg,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            f.qrCode,
                            style: AppTypography.caption.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Lihat & Simpan QR',
                          onPressed: () => _showQrDialog(f),
                          icon: Icon(Icons.qr_code_2_rounded, color: AppColors.primary),
                        ),
                        IconButton(
                          tooltip: 'Edit',
                          onPressed: () => _openFacilityForm(facility: f),
                          icon: Icon(Icons.edit_outlined, color: AppColors.textSecondary),
                        ),
                        IconButton(
                          tooltip: 'Hapus',
                          onPressed: () => _confirmDelete(
                            title: 'Hapus Fasilitas',
                            message: 'Hapus fasilitas "${f.name}"? Laporan terkait juga akan terhapus.',
                            onDelete: () => provider.deleteFacility(f.id),
                          ),
                          icon: Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildRoomsTab(FacilityProvider provider, List<Room> rooms) {
    return RefreshIndicator(
      onRefresh: () => provider.fetchAll(),
      child: Builder(
        builder: (_) {
          if (provider.isLoading && provider.rooms.isEmpty) {
            return const LoadingView();
          }
          if (rooms.isEmpty) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 80),
                EmptyStateView(
                  icon: Icons.meeting_room_outlined,
                  title: provider.rooms.isEmpty
                      ? 'Belum ada ruangan'
                      : 'Ruangan tidak ditemukan',
                  subtitle: provider.rooms.isEmpty
                      ? 'Tap Buat QR Ruangan untuk menambahkan kelas baru.'
                      : 'Ubah kata kunci pencarian atau filter lantai.',
                ),
              ],
            );
          }

          return ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            itemCount: rooms.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, idx) {
              final r = rooms[idx];
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: AppTheme.cardDecoration(),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.verifiedBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.meeting_room_outlined, color: AppColors.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.name, style: AppTypography.h3),
                          const SizedBox(height: 2),
                          Text('${r.floor} • ${r.roomNumber}', style: AppTypography.caption),
                          const SizedBox(height: 2),
                          Text(
                            '${r.qrCode.isNotEmpty ? '${r.qrCode} • ' : ''}${r.facilitiesCount} fasilitas',
                            style: AppTypography.caption.copyWith(color: AppColors.primary),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Lihat & Simpan QR',
                      onPressed: () => _showRoomQrDialog(r),
                      icon: Icon(Icons.qr_code_2_rounded, color: AppColors.primary),
                    ),
                    IconButton(
                      tooltip: 'Edit',
                      onPressed: () => _openRoomForm(room: r),
                      icon: Icon(Icons.edit_outlined, color: AppColors.textSecondary),
                    ),
                    IconButton(
                      tooltip: 'Hapus',
                      onPressed: () => _confirmDelete(
                        title: 'Hapus Ruangan',
                        message: 'Hapus ruangan "${r.roomNumber}" beserta seluruh fasilitasnya?',
                        onDelete: () => provider.deleteRoom(r.id),
                      ),
                      icon: Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
