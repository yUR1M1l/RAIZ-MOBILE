import 'package:flutter_test/flutter_test.dart';
import 'package:app_vendedor/main.dart';

void main() {
  testWidgets('Renderiza RaizVendedorApp com sucesso', (WidgetTester tester) async {
    await tester.pumpWidget(const RaizVendedorApp());
    expect(find.text('Painel da Loja'), findsOneWidget);
  });
}
