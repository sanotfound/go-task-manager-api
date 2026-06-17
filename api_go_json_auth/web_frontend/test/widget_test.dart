import 'package:flutter_test/flutter_test.dart';
import 'package:web_frontend/main.dart';

void main() {
  testWidgets('renderiza tela de login', (tester) async {
    await tester.pumpWidget(const TaskManagerApp());

    expect(find.text('Acesso ao sistema'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);
  });
}
