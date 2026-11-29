import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';

/// Halaman Bantuan dan Tentang KelompokIn.
class InfoPageScreen extends StatelessWidget {
  final bool isAbout;

  const InfoPageScreen({
    super.key,
    required this.isAbout,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(isAbout ? 'Tentang KelompokIn' : 'Bantuan'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => context.pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.pagePadding),
        children: isAbout ? _buildAboutContent() : _buildHelpContent(),
      ),
    );
  }

  List<Widget> _buildHelpContent() {
    const items = [
      (
        'Perbedaan Pemilik Kelompok vs Anggota',
        'Pemilik Kelompok dapat mengedit/menghapus kelompok serta menambah atau mengeluarkan anggota. Anggota dapat mengelola tugas, memperbarui status, memantau progres, dan berbagi file.',
      ),
      (
        'Kalkulasi Progres Tim',
        'Progres kelompok dan individu dihitung otomatis dari rasio tugas berstatus Selesai terhadap total tugas yang tersedia atau ditugaskan.',
      ),
      (
        'Batas Ukuran Upload File',
        'Setiap berkas yang diunggah ke repositori kelompok memiliki batas maksimal 10 MB untuk menjaga kinerja penyimpanan.',
      ),
    ];

    return items
        .map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.$1,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.$2,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        )
        .toList();
  }

  List<Widget> _buildAboutContent() {
    return [
      Container(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.groups_rounded,
                size: 42,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'KelompokIn',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Versi 1.0.0 · Frontend Laravel-Ready',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Platform manajemen tugas kelompok mahasiswa untuk mengatur pembagian kerja, memantau progres individu & tim, memelihara kalender deadline, dan mengelola file proyek dalam satu tempat.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                color: AppColors.textSecondary,
                height: 1.55,
              ),
            ),
          ],
        ),
      ),
    ];
  }
}

