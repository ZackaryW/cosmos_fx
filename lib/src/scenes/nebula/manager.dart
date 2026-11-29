import 'dart:ui';
import 'package:flutter/foundation.dart';

import 'base_asset.dart';

/// A layer's offset is a fraction of the viewport, with scaling about its center.
@immutable
class NebulaLayer {
  const NebulaLayer(this.id, this.kind,
      {NebulaBaseAsset? baseAsset,
      this.opacity = 1,
      this.offset = Offset.zero,
      this.scale = 1,
      this.visible = true,
      this.followSceneFlow = true,
      double? localDrift,
      this.localSpeed = 1,
      this.twinkleStrength = .65,
      this.twinkleRate = 1,
      this.tint,
      this.crispness})
      : _localDrift = localDrift,
        assert(localDrift == null || localDrift >= 0 && localDrift <= 1),
        assert(localSpeed >= 0 && localSpeed <= 2),
        assert(twinkleStrength >= 0 && twinkleStrength <= 1),
        assert(twinkleRate >= 0 && twinkleRate <= 2),
        _baseAsset = baseAsset,
        assert(opacity >= 0 && opacity <= 1),
        assert(scale > 0 && scale < double.infinity),
        assert(crispness == null || crispness >= 0 && crispness <= 1);
  final NebulaBaseAsset? _baseAsset;
  NebulaBaseAsset get baseAsset => _baseAsset ?? kind.bases.first;
  final String id;
  final NebulaLayerKind kind;
  final double opacity, scale;
  final Offset offset;
  final bool visible, followSceneFlow;
  final double? _localDrift;
  double get localDrift =>
      _localDrift ?? (kind == NebulaLayerKind.dust ? .18 : 0);
  final double localSpeed, twinkleStrength, twinkleRate;

  /// Null inherits the matching color or detail level from the theme.
  final Color? tint;
  final double? crispness;

  NebulaLayer copyWith(
          {NebulaBaseAsset? baseAsset,
          double? opacity,
          bool? followSceneFlow,
          double? localDrift,
          double? localSpeed,
          double? twinkleStrength,
          double? twinkleRate,
          Offset? offset,
          double? scale,
          bool? visible,
          Color? tint,
          double? crispness,
          bool inheritTint = false,
          bool inheritCrispness = false}) =>
      NebulaLayer(id, kind,
          baseAsset: baseAsset ?? this.baseAsset,
          followSceneFlow: followSceneFlow ?? this.followSceneFlow,
          localDrift: localDrift ?? _localDrift,
          localSpeed: localSpeed ?? this.localSpeed,
          twinkleStrength: twinkleStrength ?? this.twinkleStrength,
          twinkleRate: twinkleRate ?? this.twinkleRate,
          opacity: opacity ?? this.opacity,
          offset: offset ?? this.offset,
          scale: scale ?? this.scale,
          visible: visible ?? this.visible,
          tint: inheritTint ? null : tint ?? this.tint,
          crispness: inheritCrispness ? null : crispness ?? this.crispness);
}

/// A back-to-front stack. A manager can drive multiple independently playing views.
class NebulaSceneManager extends ChangeNotifier {
  NebulaSceneManager([Iterable<NebulaLayer> initial = orion])
      : _layers = List.of(initial) {
    final ids = <String>{};
    for (final layer in _layers) {
      _checkAsset(layer);
      if (layer.id.isEmpty || !ids.add(layer.id))
        throw ArgumentError('Layer IDs must be nonempty and unique');
    }
  }
  static const orion = [
    NebulaLayer('outer', NebulaLayerKind.outer),
    NebulaLayer('body', NebulaLayerKind.body),
    NebulaLayer('core', NebulaLayerKind.core),
    NebulaLayer('rim', NebulaLayerKind.rim),
    NebulaLayer('dust', NebulaLayerKind.dust),
    NebulaLayer('stars', NebulaLayerKind.stars),
  ];
  final List<NebulaLayer> _layers;
  List<NebulaLayer> get layers => List.unmodifiable(_layers);
  int _serial = 0;
  int _index(String id) {
    final i = _layers.indexWhere((e) => e.id == id);
    if (i < 0) throw ArgumentError.value(id, 'id', 'Unknown layer');
    return i;
  }

  String _newId(NebulaLayerKind kind) {
    String id;
    do {
      id = '${kind.name}-${++_serial}';
    } while (_layers.any((l) => l.id == id));
    return id;
  }

  static void _checkAsset(NebulaLayer layer) {
    if (layer.baseAsset.kind != layer.kind) {
      throw ArgumentError.value(
          layer.baseAsset, 'baseAsset', 'Incompatible with ${layer.kind.name}');
    }
  }

  NebulaLayer add(NebulaLayerKind kind, {NebulaBaseAsset? baseAsset}) {
    final layer = NebulaLayer(_newId(kind), kind, baseAsset: baseAsset);
    _checkAsset(layer);
    _layers.add(layer);
    notifyListeners();
    return layer;
  }

  NebulaLayer duplicate(String id) {
    final i = _index(id), old = _layers[i];
    final copy = NebulaLayer(_newId(old.kind), old.kind,
        baseAsset: old.baseAsset,
        followSceneFlow: old.followSceneFlow,
        localDrift: old.localDrift,
        localSpeed: old.localSpeed,
        twinkleStrength: old.twinkleStrength,
        twinkleRate: old.twinkleRate,
        opacity: old.opacity,
        offset: old.offset,
        scale: old.scale,
        visible: old.visible,
        tint: old.tint,
        crispness: old.crispness);
    _layers.insert(i + 1, copy);
    notifyListeners();
    return copy;
  }

  void update(NebulaLayer layer) {
    final i = _index(layer.id);
    if (_layers[i].kind != layer.kind)
      throw ArgumentError('A layer keeps its kind');
    _checkAsset(layer);
    _layers[i] = layer;
    notifyListeners();
  }

  void remove(String id) {
    _layers.removeAt(_index(id));
    notifyListeners();
  }

  /// Moves the layer to its final index in the back-to-front stack.
  void move(String id, int index) {
    RangeError.checkValidIndex(index, _layers);
    final from = _index(id);
    if (from == index) return;
    _layers.insert(index, _layers.removeAt(from));
    notifyListeners();
  }

  void restoreOrion() {
    _layers
      ..clear()
      ..addAll(orion);
    notifyListeners();
  }
}
