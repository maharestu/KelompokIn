import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../providers/auth_provider.dart';
import '../../routes/app_router.dart';
import '../../widgets/app_button.dart';

/// 3 Slide Onboarding sesuai desain Figma (`3:7328`, `3:7353`, `3:7384`).
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const _slides = [
    _OnboardingSlideData(
      title: 'Atur Tugas dengan Jelas',
      description: 'Bagi tugas ke setiap anggota dan tentukan deadline-nya.',
      buttonLabel: 'Lanjut',
    ),
    _OnboardingSlideData(
      title: 'Pantau Progres Tim',
      description:
          'Lihat perkembangan pekerjaan kelompok dan kontribusi tiap anggota secara real-time.',
      buttonLabel: 'Lanjut',
    ),
    _OnboardingSlideData(
      title: 'Kelola File dalam Satu Tempat',
      description:
          'Simpan, bagikan, dan unduh dokumen proyek kelompok dengan rapi dan aman.',
      buttonLabel: 'Mulai Sekarang',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _finishOnboarding() {
    context.read<AuthProvider>().completeOnboarding();
    context.go(AppRoutes.login);
  }

  void _handleNext() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finishOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_currentPage];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xxl,
            vertical: AppSpacing.lg,
          ),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _finishOnboarding,
                  child: const Text(
                    'Lewati',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _slides.length,
                  onPageChanged: (index) {
                    setState(() => _currentPage = index);
                  },
                  itemBuilder: (context, index) {
                    final item = _slides[index];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _OnboardingIllustration(index: index),
                        const SizedBox(height: 44),
                        Text(
                          item.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 310),
                          child: Text(
                            item.description,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 16,
                              color: AppColors.textSecondary,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              // Indikator halaman bergaya pill 22x6 seperti Figma
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_slides.length, (index) {
                  final active = index == _currentPage;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    width: 24,
                    height: 6,
                    decoration: BoxDecoration(
                      color: active ? AppColors.primary : AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 28),
              AppButton(
                label: slide.buttonLabel,
                onPressed: _handleNext,
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingSlideData {
  final String title;
  final String description;
  final String buttonLabel;

  const _OnboardingSlideData({
    required this.title,
    required this.description,
    required this.buttonLabel,
  });
}

/// Ilustrasi vektor/komponen UI yang merepresentasikan 3 layar onboarding di Figma.
class _OnboardingIllustration extends StatelessWidget {
  final int index;

  const _OnboardingIllustration({required this.index});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 230,
      height: 210,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.primaryLight, width: 1.5),
      ),
      child: switch (index) {
        0 => _buildTaskBoardIllustration(),
        1 => _buildProgressCardIllustration(),
        _ => _buildCloudFolderIllustration(),
      },
    );
  }

  Widget _buildTaskBoardIllustration() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 56,
            height: 10,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(height: 18),
          _checkRow(true, 100),
          const SizedBox(height: 14),
          _checkRow(true, 85),
          const SizedBox(height: 14),
          _checkRow(false, 95),
        ],
      ),
    );
  }

  Widget _checkRow(bool checked, double width) {
    return Row(
      children: [
        Icon(
          checked ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          color: checked ? AppColors.primary : AppColors.borderStrong,
          size: 20,
        ),
        const SizedBox(width: 10),
        Container(
          width: width,
          height: 10,
          decoration: BoxDecoration(
            color: checked ? AppColors.primaryLight : AppColors.surfaceSubtle,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
      ],
    );
  }

  Widget _buildProgressCardIllustration() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _memberBarRow(0.85, AppColors.primary),
          const SizedBox(height: 16),
          _memberBarRow(0.65, AppColors.info),
          const SizedBox(height: 16),
          _memberBarRow(1.0, AppColors.success),
        ],
      ),
    );
  }

  Widget _memberBarRow(double value, Color color) {
    return Row(
      children: [
        CircleAvatar(
          radius: 13,
          backgroundColor: color.withValues(alpha: 0.16),
          child: Icon(Icons.person_rounded, size: 15, color: color),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 9,
              backgroundColor: AppColors.surfaceSubtle,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCloudFolderIllustration() {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 156,
          height: 120,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.folder_copy_rounded,
                size: 56,
                color: AppColors.primary,
              ),
              SizedBox(height: 8),
              Text(
                'PDF · DOCX · ZIP',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Positioned(
          top: 12,
          right: 16,
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.cloud_upload_rounded,
              size: 16,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}

