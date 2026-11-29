import 'package:flutter/material.dart';
import 'core/constants/app_colors.dart';
import 'core/constants/app_spacing.dart';
import 'core/theme/app_theme.dart';
import 'widgets/app_button.dart';
import 'widgets/state_views.dart';

void main() {
  runApp(const KelompokInApp());
}

/// Entry point aplikasi KelompokIn.
/// Pada Fase 1 menampilkan preview fondasi Design System; pada Fase 2 akan
/// dihubungkan dengan MultiProvider dan GoRouter (Auth Flow + Main Shell).
class KelompokInApp extends StatelessWidget {
  const KelompokInApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KelompokIn',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const _FoundationPreviewPage(),
    );
  }
}

class _FoundationPreviewPage extends StatelessWidget {
  const _FoundationPreviewPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('KelompokIn — Fase 1')),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.pagePadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const EmptyStateView(
              icon: Icons.groups_rounded,
              title: 'Fondasi Design System & Mock Repository Siap',
              description:
                  'Model ERD (users, groups, group_members, tasks, files), tema Material 3, dan komponen reusable telah terpasang.',
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: 'Primary Button Ready',
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Fase 1 Design System aktif'),
                    backgroundColor: AppColors.primary,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
