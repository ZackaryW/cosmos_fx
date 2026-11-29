import 'package:cosmos_fx/scenes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nebula_web/stack_editor.dart';

void main() {
  testWidgets('list insertion indices map to the reversed scene stack',
      (tester) async {
    final manager = NebulaSceneManager(NebulaSceneManager.orion.take(3));
    addTearDown(manager.dispose);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListenableBuilder(
          listenable: manager,
          builder: (_, __) =>
              StackEditor(manager: manager, theme: NebulaTheme.orion),
        ),
      ),
    ));
    Future<void> reorder(int from, int to) async {
      final handles = find.byType(ReorderableDragStartListener);
      final start = tester.getCenter(handles.at(from));
      final target = tester.getCenter(handles.at(to));
      final distance = target - start;
      await tester.timedDragFrom(
          start,
          distance + Offset(0, 4 * distance.dy.sign),
          const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
    }

    await reorder(0, 1);
    expect(manager.layers.map((layer) => layer.id), ['outer', 'core', 'body']);
    await reorder(1, 0);
    expect(manager.layers.map((layer) => layer.id), ['outer', 'body', 'core']);
    await reorder(0, 2);
    expect(manager.layers.map((layer) => layer.id), ['core', 'outer', 'body']);
  });
}
