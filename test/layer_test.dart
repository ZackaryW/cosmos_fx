import 'dart:ui';
import 'package:cosmos_fx/engine.dart';
import 'package:flutter_test/flutter_test.dart';

class Still extends FxLayer {
  @override
  void paint(Canvas canvas, Size size) {}
}

void main() {
  test('static custom layers request no continuous animation', () {
    expect(Still().animating, isFalse);
  });
}
