import 'package:flutter_test/flutter_test.dart';
import 'package:kelompokin/main.dart';

void main() {
  testWidgets('KelompokIn app renders Fase 1 foundation screen', (tester) async {
    await tester.pumpWidget(const KelompokInApp());
    expect(find.text('KelompokIn — Fase 1'), findsOneWidget);
  });
}
