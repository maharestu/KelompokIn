import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelompokin/app.dart';
import 'package:kelompokin/screens/profile/account_screen.dart';

void main() {
  testWidgets(
    'End-to-end flow: Splash -> Onboarding -> Login -> Dashboard -> Tabs -> Logout',
    (tester) async {
      await tester.pumpWidget(
        const KelompokInApp(useMock: true, mockDelay: Duration.zero),
      );

      expect(find.text('KelompokIn'), findsOneWidget);

      // 1. Tunggu Splash selesai (~900ms) -> masuk Onboarding
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Atur Tugas dengan Jelas'), findsOneWidget);

      // 2. Lewati Onboarding -> masuk Login
      await tester.tap(find.text('Lewati'));
      await tester.pumpAndSettle();
      expect(find.text('Masuk'), findsOneWidget);

      // 3. Login sebagai Budi (Owner Project Laravel, Member Project Flutter)
      final demoChip = find.text('Budi (Pemilik & Anggota)');
      await tester.ensureVisible(demoChip);
      await tester.tap(demoChip);
      await tester.pump();

      final loginBtn = find.text('Masuk');
      await tester.ensureVisible(loginBtn);
      await tester.tap(loginBtn);
      await tester.pumpAndSettle();

      // 4. Beranda menampilkan daftar kelompok
      expect(find.text('Halo, Budi Santoso'), findsOneWidget);
      expect(find.text('Project Laravel'), findsOneWidget);

      // 5. Buka Detail Kelompok -> Tab Anggota -> Tab Tugas
      await tester.tap(find.text('Project Laravel'));
      await tester.pumpAndSettle();
      expect(find.text('Progres Kelompok'), findsOneWidget);

      await tester.tap(find.text('Anggota'));
      await tester.pumpAndSettle();
      expect(find.text('Daftar Anggota'), findsOneWidget);
      expect(find.text('Budi Santoso'), findsOneWidget);

      // Kembali ke Beranda
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pumpAndSettle();

      // 6. Pindah ke Tab Tugas, Tab File, dan Tab Akun -> Logout
      await tester.tap(find.text('Tugas'));
      await tester.pumpAndSettle();
      expect(find.text('Tugas Saya'), findsOneWidget);

      await tester.tap(find.text('File'));
      await tester.pumpAndSettle();
      expect(find.text('PRD_KelompokIn_Final.pdf'), findsOneWidget);

      await tester.tap(find.text('Akun'));
      await tester.pumpAndSettle();
      expect(find.text('budi@email.com'), findsOneWidget);

      final logoutBtn = find.text('Keluar');
      await tester.scrollUntilVisible(
        logoutBtn,
        200,
        scrollable: find.descendant(
          of: find.byType(AccountScreen),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.tap(logoutBtn);
      await tester.pumpAndSettle();

      // Konfirmasi dialog Logout
      await tester.tap(find.text('Keluar').last);
      await tester.pumpAndSettle();

      // Kembali ke halaman Login
      expect(find.text('Masuk'), findsOneWidget);
    },
  );
}
