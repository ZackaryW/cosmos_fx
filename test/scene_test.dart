import 'dart:ui';
import 'package:cosmos_fx/engine.dart';
import 'package:flutter_test/flutter_test.dart';

class Probe extends FxLayer {
  Duration sampled = Duration.zero;
  final advances = <Duration>[];
  final events = <Object>[];
  @override
  void sample(Duration t) => sampled = t;
  @override
  void advance(Duration d, List<Object> input) {
    advances.add(d);
    events.addAll(input);
  }

  @override
  void paint(Canvas c, Size s) {}
}

void main() {
  test(
      'mixed scene preserves queued input and live state across seek and repaints',
      () {
    final layer = Probe(), scene = FxScene([layer]);
    scene.advance(const Duration(seconds: 5));
    scene.enqueue('pointer');
    scene.seek(const Duration(seconds: 1));
    expect(layer.sampled, const Duration(seconds: 1));
    expect(layer.events, isEmpty);
    scene.advance(const Duration(milliseconds: 20));
    final recorder = PictureRecorder(), canvas = Canvas(recorder);
    scene.paint(canvas, const Size(10, 10));
    scene.paint(canvas, const Size(10, 10));
    expect(layer.events, ['pointer']);
    expect(layer.advances,
        [const Duration(seconds: 5), const Duration(milliseconds: 20)]);
    expect(layer.sampled, const Duration(milliseconds: 1020));
    recorder.endRecording().dispose();
    scene.dispose();
  });
}
