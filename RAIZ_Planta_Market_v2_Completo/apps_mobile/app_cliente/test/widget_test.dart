import 'package:flutter_test/flutter_test.dart';
import 'package:app_cliente/main.dart';

void main() {
  testWidgets('Renderiza RaizClienteApp com sucesso', (WidgetTester tester) async {
    await tester.pumpWidget(const RaizClienteApp());
    expect(find.text('RAIZ • Marketplace de Plantas'), findsOneWidget);
  });
}
