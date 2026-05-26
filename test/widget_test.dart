import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rifa_control/main.dart';

void main() {
  testWidgets('Root widget initialization test', (WidgetTester tester) async {
    // Constrói o app e dispara o primeiro frame
    await tester.pumpWidget(const ProviderScope(child: RifaControlApp()));

    // Verifica que o aplicativo inicializa e exibe o título principal do app
    expect(find.text('RifaControl'), findsOneWidget);
  });
}
