import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelompokin/app.dart';

void main() {
  testWidgets('Splash navigates to Onboarding and Login flow', (tester) async {
    await tester.pumpWidget(
      const KelompokInApp(mockDelay: Duration.zero),
    );

    expect(find.text('KelompokIn'), findsOneWidget);

    // Tunggu inisialisasi Splash selesai (~900ms)
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    // Harus masuk ke Onboarding slide 1
    expect(find.text('Atur Tugas dengan Jelas'), findsOneWidget);
    expect(find.text('Lewati'), findsOneWidget);

    // Lewati onboarding -> masuk ke LoginScreen
    await tester.tap(find.text('Lewati'));
    await tester.pumpAndSettle();

    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Daftar'), findsOneWidget);

    // Quick-fill akun demo Budi lalu tekan Masuk
    final demoChip = find.text('Budi (Pemilik & Anggota)');
    await tester.ensureVisible(demoChip);
    await tester.tap(demoChip);
    await tester.pump();

    final loginButton = find.text('Masuk');
    await tester.ensureVisible(loginButton);
    await tester.tap(loginButton);
    await tester.pumpAndSettle();

    // Berhasil masuk ke MainShell tab Beranda
    expect(find.text('Halo, Budi Santoso'), findsOneWidget);
    expect(find.byType(Scaffold), findsWidgets);
  });
}
