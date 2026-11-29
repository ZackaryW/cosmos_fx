import 'dart:math' as math;
import 'dart:ui';
import 'package:cosmos_fx/engine.dart';
import 'package:flutter/foundation.dart';

class StrokePoint {
  const StrokePoint(this.position, {this.startsStroke = false});
  final Offset position;
  final bool startsStroke;
}

class _Sparkle {
  _Sparkle(this.slot);
  final int slot;
  Offset origin = Offset.zero;
  double scale = 0, sideways = 0, rise = 0;
  int rgb = 0;
}

typedef PoolCounts = ({int active, int allocated, int mask});

class SparkleLayer extends FxLayer {
  SparkleLayer(this.sprite);
  static const capacity = 24;
  static const lifetime = Duration(seconds: 2);
  static const _spacing = 9.0;
  static const _colors = [0xffd990, 0xffedce, 0xa3c8ff, 0xc1a5ff];
  final Image sprite;
  int _allocated = 0, _emissions = 0;
  late final _pool =
      ParticlePool<_Sparkle>(capacity, () => _Sparkle(_allocated++));
  final counts = ValueNotifier<PoolCounts>((active: 0, allocated: 0, mask: 0));
  final _batch = SpriteBatch(capacity);
  final _paint = Paint()..filterQuality = FilterQuality.low;
  Offset? _previous;
  double _untilNext = _spacing;

  @override
  bool get animating => _pool.activeCount > 0;

  void _emit(Offset position) {
    final i = _emissions++;
    _pool.emit(lifetime, (s) {
      s.origin = position;
      s.scale = .27 + (i * 7 % 13) * .032;
      s.rise = 8 + (i * 7 % 23).toDouble();
      s.sideways = math.sin(i * 2.4) * 14;
      s.rgb = _colors[i % _colors.length];
    });
  }

  void _stroke(StrokePoint point) {
    final start = _previous, end = point.position;
    _previous = end;
    if (point.startsStroke || start == null) {
      _emit(end);
      _untilNext = _spacing;
      return;
    }
    final segment = end - start, length = segment.distance;
    if (length == 0) return;
    var distance = _untilNext;
    while (distance <= length) {
      _emit(start + segment * (distance / length));
      distance += _spacing;
    }
    _untilNext = distance - length;
  }

  @override
  void advance(Duration delta, List<Object> input) {
    _pool.advance(delta);
    for (final event in input) {
      if (event is StrokePoint) _stroke(event);
    }
    var mask = 0;
    for (final slot in _pool.active) {
      mask |= 1 << slot.value.slot;
    }
    counts.value = (
      active: _pool.activeCount,
      allocated: _pool.allocatedCount,
      mask: mask
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    _batch.clear();
    for (final slot in _pool.active) {
      final s = slot.value;
      final age = slot.age.inMicroseconds / lifetime.inMicroseconds;
      final remaining = 1 - age;
      final scale = s.scale * (.35 + .65 * remaining);
      final x = s.origin.dx + s.sideways * age;
      final y = s.origin.dy - s.rise * age;
      _batch.add(const Rect.fromLTWH(0, 0, 64, 64),
          x: x - 32 * scale,
          y: y - 32 * scale,
          scos: scale,
          color: ((255 * remaining * remaining).round() << 24) | s.rgb);
    }
    _batch.draw(canvas, sprite, _paint);
  }

  void dispose() => counts.dispose();
}
