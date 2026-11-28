import 'dart:typed_data';
import 'dart:ui';

/// Packed drawRawAtlas inputs. Translations locate the sprite's local origin.
class SpriteBatch {
  SpriteBatch(this.capacity)
      : _transforms = Float32List(capacity * 4),
        _rects = Float32List(capacity * 4),
        _colors = Int32List(capacity);
  final int capacity;
  final Float32List _transforms, _rects;
  final Int32List _colors;
  // Views share the fixed arrays. Cache the last used prefix rather than
  // retaining a separate set of views for every historical particle count.
  int _viewLength = -1;
  late Float32List _visibleTransforms, _visibleRects;
  late Int32List _visibleColors;
  int _count = 0;
  int get count => _count;
  void clear() => _count = 0;

  void add(Rect source,
      {required double x,
      required double y,
      double scos = 1,
      double ssin = 0,
      int color = 0xffffffff}) {
    if (_count >= capacity) throw StateError('Sprite batch is full');
    final i = _count * 4;
    _transforms[i] = scos;
    _transforms[i + 1] = ssin;
    _transforms[i + 2] = x;
    _transforms[i + 3] = y;
    _rects[i] = source.left;
    _rects[i + 1] = source.top;
    _rects[i + 2] = source.right;
    _rects[i + 3] = source.bottom;
    _colors[_count++] = color;
  }

  void draw(Canvas canvas, Image atlas, Paint paint) {
    if (_count == 0) return;
    if (_viewLength != _count) {
      _visibleTransforms = Float32List.sublistView(_transforms, 0, _count * 4);
      _visibleRects = Float32List.sublistView(_rects, 0, _count * 4);
      _visibleColors = Int32List.sublistView(_colors, 0, _count);
      _viewLength = _count;
    }
    canvas.drawRawAtlas(atlas, _visibleTransforms, _visibleRects,
        _visibleColors, BlendMode.modulate, null, paint);
  }
}
