import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'layer.dart';

/// Mutable state for one scene instance. Its creator owns its lifetime.
class FxScene extends ChangeNotifier {
  FxScene(Iterable<FxLayer> layers) : layers = List.unmodifiable(layers) {
    for (final layer in this.layers) {
      layer.sample(Duration.zero);
    }
  }
  final List<FxLayer> layers;
  final List<Object> _pending = [];
  Duration _position = Duration.zero;
  Duration get position => _position;
  bool get animating =>
      _pending.isNotEmpty || layers.any((layer) => layer.animating);

  void enqueue(Object input) {
    _pending.add(input);
    notifyListeners();
  }

  void seek(Duration time) {
    _position = time;
    for (final layer in layers) {
      layer.sample(time);
    }
    notifyListeners();
  }

  void advance(Duration delta) {
    if (delta.isNegative) throw ArgumentError.value(delta);
    final inputs = _pending.isEmpty
        ? const <Object>[]
        : List<Object>.unmodifiable(_pending);
    _pending.clear();
    _position += delta;
    for (final layer in layers) {
      layer.advance(delta, inputs);
      layer.sample(_position);
    }
    notifyListeners();
  }

  /// Request a repaint and re-evaluate demand after a layer setting changes.
  void invalidate() => notifyListeners();

  void paint(Canvas canvas, Size size) {
    for (final layer in layers) {
      canvas.save();
      try {
        layer.paint(canvas, size);
      } finally {
        canvas.restore();
      }
    }
  }
}
