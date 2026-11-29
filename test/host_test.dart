import 'dart:ui' as ui;
import 'package:cosmos_fx/engine.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class Block extends FxLayer {
  Block(this.name, this.order);
  final String name;
  final List<String> order;
  final deltas = <Duration>[];
  bool moving = false;
  @override
  bool get animating => moving;
  @override
  void advance(Duration d, List<Object> input) {
    deltas.add(d);
  }

  @override
  void paint(ui.Canvas c, ui.Size s) {
    order.add(name);
    c.drawRect(ui.Rect.fromLTWH(0, 0, name == 'blue' ? 20 : 40, 40),
        ui.Paint()..color = ui.Color(name == 'blue' ? 0xff0000ff : 0xffff0000));
  }
}

void main() {
  testWidgets('ordered layers follow caller clock and detach cleanly',
      (tester) async {
    final order = <String>[], a = Block('red', order), b = Block('blue', order);
    final scene = FxScene([a, b]), clock = FxClock();
    await tester.pumpWidget(FxSceneView(scene: scene, clock: clock));
    expect(order, ['red', 'blue']);
    clock.seek(const Duration(seconds: 1));
    clock.advance(const Duration(milliseconds: 10));
    expect(scene.position, const Duration(milliseconds: 1010));
    await tester.pumpWidget(const SizedBox());
    clock.advance(const Duration(seconds: 1));
    expect(a.deltas.length, 1);
    clock.dispose();
    scene.dispose();
  });
  for (final policy in FxTabReturn.values) {
    testWidgets('tab return: $policy accounts for hidden time once',
        (tester) async {
      final scene = FxScene([Block('blue', [])..moving = true]);
      final binding = tester.binding;
      await tester.pumpWidget(FxSceneView(scene: scene, tabReturn: policy));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      final start = scene.position;
      binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump(const Duration(seconds: 90));
      expect(scene.position, start);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      final resumed = start +
          (policy == FxTabReturn.catchUp
              ? const Duration(seconds: 90)
              : Duration.zero);
      expect(scene.position, resumed);
      await tester.pump(const Duration(milliseconds: 16));
      expect(scene.position, resumed + const Duration(milliseconds: 16));
      await tester.pumpWidget(
          FxSceneView(scene: scene, paused: true, tabReturn: policy));
      final held = scene.position;
      binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump(const Duration(minutes: 3));
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(FxSceneView(scene: scene, tabReturn: policy));
      await tester.pump();
      expect(scene.position, held);
      await tester.pumpWidget(const SizedBox());
      scene.dispose();
    });
  }

  testWidgets('pause, idle, and wake reset elapsed baseline', (tester) async {
    final b = Block('blue', [])..moving = true;
    final scene = FxScene([b]);
    await tester.pumpWidget(FxSceneView(scene: scene));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(b.deltas.last, const Duration(milliseconds: 16));
    await tester.pumpWidget(FxSceneView(scene: scene, paused: true));
    final pausedTime = scene.position;
    await tester.pump(const Duration(seconds: 20));
    expect(scene.position, pausedTime);
    await tester.pumpWidget(FxSceneView(scene: scene));
    await tester.pump();
    expect(b.deltas.last, Duration.zero);
    b.moving = false;
    scene.invalidate();
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    await tester.pump(const Duration(minutes: 1));
    scene.enqueue('wake');
    await tester.pump();
    expect(b.deltas.last, Duration.zero);
    await tester.pumpWidget(const SizedBox());
    scene.dispose();
  });
}
