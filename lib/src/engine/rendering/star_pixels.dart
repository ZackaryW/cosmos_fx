import 'dart:math' as math;
import 'dart:typed_data';

/// Writes the soft point and diffraction spike used by Cosmos star fields.
void fillStarPixels(Uint8List rgba,
    {required double angle, required double halo}) {
  final c = math.cos(angle), s = math.sin(angle);
  for (var y = 0; y < 64; y++) {
    for (var x = 0; x < 128; x++) {
      final dx = x % 64 - 31.5, dy = y - 31.5;
      final r = math.sqrt(dx * dx + dy * dy);
      var glow =
          math.exp(-r * r / 7) + .48 * math.exp(-r * r / (35 + 25 * halo));
      if (x >= 64) {
        final a = (c * dx + s * dy).abs(), b = (c * dy - s * dx).abs();
        glow +=
            .9 * (math.exp(-a / 1.1 - b / 10) + math.exp(-b / 1.1 - a / 10));
      }
      final t = ((32 - r) / 4).clamp(0.0, 1.0);
      final alpha = (glow * (t * t * (3 - 2 * t))).clamp(0.0, 1.0);
      final i = (y * 128 + x) * 4;
      rgba[i] = rgba[i + 1] = rgba[i + 2] = 255;
      rgba[i + 3] = (alpha * 255).round();
    }
  }
}
