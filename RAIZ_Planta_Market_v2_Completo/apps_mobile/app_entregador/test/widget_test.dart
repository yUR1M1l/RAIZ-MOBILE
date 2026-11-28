import 'package:flutter_test/flutter_test.dart';
import 'package:app_entregador/main.dart';

void main() {
  testWidgets('Renderiza RaizEntregadorApp com sucesso', (WidgetTester tester) async {
    await tester.pumpWidget(const RaizEntregadorApp());
    expect(find.text('Painel do Entregador'), findsOneWidget);
  });
}
