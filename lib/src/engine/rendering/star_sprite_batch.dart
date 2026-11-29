import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'sprite_batch.dart';
import 'star_pixels.dart';

/// Fixed-capacity sprite submission for points, diffraction spikes and trails.
/// All batches share one immutable 136 × 64 atlas for the rendering isolate.
class StarSpriteBatch {
  StarSpriteBatch(int capacity) : _batch = SpriteBatch(capacity);
  final SpriteBatch _batch;
  final Paint _paint = Paint()..filterQuality = FilterQuality.low;
  static final Image _atlas = _makeAtlas();
  static const _point = Rect.fromLTWH(0, 0, 64, 64);
  static const _spike = Rect.fromLTWH(64, 0, 64, 64);
  int get capacity => _batch.capacity;
  int get count => _batch.count;
  void clear() => _batch.clear();

  /// [radius] is the half extent of the sprite, including its outer halo.
  void star(Offset center, double radius, int argb,
      {bool spiked = true, double angle = 0}) {
    if (radius <= 0 || argb >>> 24 == 0) return;
    final scale = radius / 32;
    final c = angle == 0 ? scale : scale * math.cos(angle);
    final s = angle == 0 ? 0.0 : scale * math.sin(angle);
    _batch.add(spiked ? _spike : _point,
        scos: c,
        ssin: s,
        x: center.dx - 32 * (c - s),
        y: center.dy - 32 * (s + c),
        color: argb);
  }

  /// Submits a rotated strip from the same atlas, with independent length and width.
  void trail(Offset tail, Offset head, double width, int argb) {
    final delta = head - tail;
    final length = delta.distance;
    if (length <= 0 || width <= 0 || argb >>> 24 == 0) return;
    final scale = math.max(length, width) / 4;
    final source = Rect.fromLTWH(130, 2, length / scale, width / scale);
    final dx = delta.dx / length, dy = delta.dy / length;
    _batch.add(source,
        scos: dx * scale,
        ssin: dy * scale,
        x: tail.dx + dy * width / 2,
        y: tail.dy - dx * width / 2,
        color: argb);
  }

  void draw(Canvas canvas) {
    if (count > 0) _batch.draw(canvas, _atlas, _paint);
  }

  static Image _makeAtlas() {
    final pixels = Uint8List(128 * 64 * 4);
    fillStarPixels(pixels, angle: 0, halo: .5);
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint()..isAntiAlias = false;
    // Record horizontal runs once, making the atlas available synchronously
    // even to a CustomPainter on its first frame.
    for (var y = 0; y < 64; y++) {
      var x = 0;
      while (x < 128) {
        final start = x;
        final alpha = pixels[(y * 128 + x++) * 4 + 3];
        while (x < 128 && pixels[(y * 128 + x) * 4 + 3] == alpha) {
          x++;
        }
        if (alpha == 0) continue;
        paint.color = Color.fromARGB(alpha, 255, 255, 255);
        canvas.drawRect(
            Rect.fromLTRB(
                start.toDouble(), y.toDouble(), x.toDouble(), y + 1.0),
            paint);
      }
    }
    canvas.drawRect(const Rect.fromLTWH(128, 0, 8, 8),
        paint..color = const Color(0xffffffff));
    final picture = recorder.endRecording();
    try {
      return picture.toImageSync(136, 64);
    } finally {
      picture.dispose();
    }
  }
}
