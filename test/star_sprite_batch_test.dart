import 'package:cosmos_fx/engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('fields share their atlas and skip empty frames', () {
    final a = StarSpriteBatch(2), b = StarSpriteBatch(1);
    final canvas = TestRecordingCanvas();
    a.draw(canvas);
    expect(canvas.invocations, isEmpty);
    a.star(const Offset(10, 14), 8, 0xff77ccff);
    a.trail(const Offset(2, 3), const Offset(10, 14), 2, 0xffffffff);
    b.star(const Offset(0, 0), 1, 0xffffffff, spiked: false);
    a.draw(canvas);
    b.draw(canvas);
    final draws = canvas.invocations
        .map((v) => v.invocation.positionalArguments)
        .toList();
    expect(draws, hasLength(2));
    expect(identical(draws[0][0], draws[1][0]), isTrue);
    expect(draws[0][1], hasLength(8));
    expect((draws[0][2] as List<double>).take(4), [64, 0, 128, 64]);
    expect(draws[1][2], [0, 0, 64, 64]);
    a.clear();
    a.star(const Offset(0, 0), 2, 0x00ffffff);
    a.draw(canvas);
    expect(canvas.invocations, hasLength(2));
  });
}
