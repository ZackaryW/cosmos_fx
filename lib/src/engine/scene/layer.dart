import 'dart:ui';

/// Per-instance drawing state. Update callbacks run before painting.
abstract class FxLayer {
  bool get animating => false;
  void sample(Duration position) {}
  void advance(Duration delta, List<Object> input) {}
  void paint(Canvas canvas, Size size);
}
