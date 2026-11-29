import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:extend_engine/main.dart';
import 'package:extend_engine/sparkle_layer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Image extends Fake implements ui.Image {}

class _Capture extends Fake implements ui.Canvas {
  List<double> transforms = [];
  List<int> colors = [];
  @override
  void drawRawAtlas(ui.Image atlas, Float32List transforms, Float32List rects,
      Int32List? colors, ui.BlendMode? mode, ui.Rect? cull, ui.Paint paint) {
    this.transforms = transforms.toList();
    this.colors = colors!.toList();
  }
}

void main() {
  test('long stroke recycles oldest, fades, expires, and uses an existing slot',
      () {
    final layer = SparkleLayer(_Image());
    layer.advance(Duration.zero, const [
      StrokePoint(Offset.zero, startsStroke: true),
      StrokePoint(Offset(360, 0)),
    ]);
    expect(layer.counts.value.active, 24);
    expect(layer.counts.value.allocated, 24);
    final capture = _Capture();
    layer.paint(capture, const Size(400, 150));
    double center(int index) =>
        capture.transforms[index * 4 + 2] + 32 * capture.transforms[index * 4];
    expect(center(0), closeTo(153, .001));
    expect(center(23), closeTo(360, .001));
    expect((capture.colors.first >> 24) & 0xff, 255);
    layer.advance(const Duration(seconds: 1), []);
    layer.paint(capture, const Size(400, 150));
    expect((capture.colors.first >> 24) & 0xff, 64);
    layer.advance(const Duration(seconds: 1), []);
    expect(layer.counts.value, (active: 0, allocated: 24, mask: 0));
    expect(layer.animating, false);
    layer.advance(
        Duration.zero, const [StrokePoint(Offset(10, 30), startsStroke: true)]);
    expect(layer.counts.value.active, 1);
    expect(layer.counts.value.allocated, 24);
    expect(layer.animating, true);
    layer.dispose();
  });

  testWidgets('a second pointer stroke wakes the idle host and reuses slots',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SparkleDemo()));
    final surface = find.byKey(const ValueKey('drawing-surface'));
    final origin = tester.getTopLeft(surface) + const Offset(10, 20);
    final gesture = await tester.startGesture(origin);
    await gesture.moveBy(const Offset(340, 35));
    await gesture.up();
    await tester.pump();
    await tester.pump();
    expect(find.bySemanticsLabel('Active 24'), findsOneWidget);
    expect(find.bySemanticsLabel('Allocated 24'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(find.bySemanticsLabel('Active 0'), findsOneWidget);
    expect(tester.binding.transientCallbackCount, 0);
    await tester.tapAt(origin + const Offset(30, 0));
    await tester.pump();
    await tester.pump();
    expect(find.bySemanticsLabel('Active 1'), findsOneWidget);
    expect(find.bySemanticsLabel('Allocated 24'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
