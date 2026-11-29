import 'package:cosmos_fx/scenes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nebula_web/scene_controls.dart';

void main() {
  testWidgets('global color field can reopen and edit a theme', (tester) async {
    var theme = NebulaTheme.orion;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: StatefulBuilder(
      builder: (context, setState) => SceneControls(
        theme: theme,
        onChanged: (next) => setState(() => theme = next),
        onReset: () {},
        playback: const SizedBox(),
      ),
    ))));
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('Color'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.enterText(
          find.byType(TextField), i == 0 ? 'abcdef' : '123456');
      await tester.pump();
      await tester.tap(find.text('Color'));
      await tester.pumpAndSettle();
    }
    // ignore: deprecated_member_use // Flutter 3.27.
    expect(theme.palette.gradient.body.value, 0xff123456);
  });
}
