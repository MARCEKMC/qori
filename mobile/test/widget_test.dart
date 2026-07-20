import 'package:flutter_test/flutter_test.dart';
import 'package:qori/main.dart';

void main() {
  testWidgets('La app arranca sin errores', (tester) async {
    await tester.pumpWidget(const QoriBootstrap());
    expect(find.byType(QoriBootstrap), findsOneWidget);
  });
}
