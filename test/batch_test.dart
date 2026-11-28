import 'dart:typed_data';
import 'dart:ui';
import 'package:cosmos_fx/engine.dart';
import 'package:flutter_test/flutter_test.dart';

class Capture extends Fake implements Canvas {
  final draws = <Float32List>[];
  @override
  void drawRawAtlas(Image a, Float32List t, Float32List r, Int32List? c,
      BlendMode? b, Rect? rect, Paint p) {
    draws.add(t);
  }
}

class Atlas extends Fake implements Image {}

void main() {
  test('submits active prefix from the same backing storage in order', () {
    final b = SpriteBatch(3), c = Capture(), atlas = Atlas(), paint = Paint();
    void append(double x) => b.add(const Rect.fromLTWH(0, 0, 4, 4), x: x, y: 0);
    append(1);
    append(2);
    append(3);
    b.draw(c, atlas, paint);
    expect(c.draws.single, [1, 0, 1, 0, 1, 0, 2, 0, 1, 0, 3, 0]);
    b.clear();
    append(9);
    b.draw(c, atlas, paint);
    b.clear();
    b.draw(c, atlas, paint);
    expect(c.draws.length, 2);
    expect(c.draws.last, [1, 0, 9, 0]);
    expect(
        c.draws.first[2], 9); // The old and new views alias the same storage.
  });
}
