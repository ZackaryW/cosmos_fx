import 'dart:ui';
import 'package:cosmos_fx/engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('render pooled geometry and a standalone atlas into real pixels',
      () async {
    final pool = ParticlePool(1, () => [3.0]);
    pool.emit(const Duration(seconds: 1), (p) => p[0] = 3);
    final recorder = PictureRecorder(), canvas = Canvas(recorder);
    final white = Paint()..color = const Color(0xffffffff);
    for (final slot in pool.active) {
      canvas.drawCircle(Offset(slot.value[0], 3), 2, white);
    }
    final sprite = PictureRecorder();
    Canvas(sprite).drawRect(const Rect.fromLTWH(0, 0, 2, 2), white);
    final source = sprite.endRecording(), atlas = await source.toImage(2, 2);
    final batch = SpriteBatch(1)
      ..add(const Rect.fromLTWH(0, 0, 2, 2), x: 8, y: 2);
    batch.draw(canvas, atlas, white);
    final picture = recorder.endRecording(),
        frame = await picture.toImage(12, 6);
    final bytes = (await frame.toByteData())!;
    int alpha(int x, int y) => bytes.getUint8(4 * (y * 12 + x) + 3);
    expect(alpha(3, 3), 255);
    expect(alpha(8, 2), 255);
    expect(alpha(6, 2), 0);
    frame.dispose();
    picture.dispose();
    atlas.dispose();
    source.dispose();
  });
}
