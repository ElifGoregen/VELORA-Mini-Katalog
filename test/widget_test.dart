import 'package:flutter_test/flutter_test.dart';
import 'package:mini_katalog/main.dart';

void main() {
  testWidgets('VELORA uygulaması başlatılabiliyor',
      (WidgetTester tester) async {
    await tester.pumpWidget(const VeloraApp());

    expect(find.byType(VeloraApp), findsOneWidget);
  });
}