import 'dart:ui' as ui;

/// Prepare one white sprite. The batch tints and scales it for each sparkle.
ui.Image createSparkleSprite() {
  const center = ui.Offset(32, 32);
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawCircle(
      center,
      31,
      ui.Paint()
        ..shader = ui.Gradient.radial(center, 31, const [
          ui.Color(0xdfffffff),
          ui.Color(0x36ffffff),
          ui.Color(0x00ffffff)
        ], const [
          0,
          .36,
          1
        ]));
  final rays = ui.Path()
    ..moveTo(32, 1)
    ..quadraticBezierTo(34, 29, 57, 32)
    ..quadraticBezierTo(34, 35, 32, 63)
    ..quadraticBezierTo(30, 35, 7, 32)
    ..quadraticBezierTo(30, 29, 32, 1)
    ..close();
  canvas.drawPath(rays, ui.Paint()..color = const ui.Color(0xffffffff));
  final picture = recorder.endRecording();
  try {
    return picture.toImageSync(64, 64);
  } finally {
    picture.dispose();
  }
}
