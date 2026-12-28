import 'package:agora_e_depois/src/data/seed.dart';
import 'package:agora_e_depois/src/ui/adult/home_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'widget_harness.dart';

void main() {
  testWidgets('home lists the boards and a quick timer', (tester) async {
    await pumpDaysteps(
      tester,
      (_) => const HomeScreen(),
      setup: (repo) => seedExampleBoards(repo, symbolExists: (_) => true),
    );
    expect(find.text('Apoiar o app ❤️'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Apoiar com doação'),
        findsOneWidget);
    await tester.scrollUntilVisible(find.text('Manhã'), 200);
    expect(find.text('Manhã'), findsOneWidget);
    expect(find.text('Hora de dormir'), findsOneWidget);
    expect(find.text('Lição de casa, depois tablet'), findsOneWidget);
    expect(find.text('9 passos'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Mostrar'), findsNWidgets(4));

    await tester.scrollUntilVisible(find.text('Temporizador visual'), 200);
    expect(find.text('5 min'), findsOneWidget);
  });

  testWidgets('new board asks what kind to make', (tester) async {
    await pumpDaysteps(tester, (_) => const HomeScreen());
    expect(find.text('Nenhum quadro ainda'), findsOneWidget);

    await tester.tap(find.text('Novo quadro'));
    await settle(tester);
    expect(find.text('Rotina'), findsOneWidget);
    expect(find.text('Quadro primeiro–depois'), findsOneWidget);
  });
}
