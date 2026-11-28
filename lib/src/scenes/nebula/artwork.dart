import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'generator.dart';

/// Active leases share procedural sprites; the last release frees their pixels.
class NebulaArtwork {
  NebulaArtwork._(this.seed, this.recipe, this.bundle, this.directory);
  static final _detailProgram = ui.FragmentProgram.fromAsset(
      'packages/cosmos_fx/shaders/nebula_detail.frag');
  late final ui.FragmentProgram detailProgram;
  final int seed;
  final NebulaRecipe recipe;
  final AssetBundle? bundle;
  final String? directory;
  static final _cache =
      <(int, NebulaRecipe, AssetBundle?, String?), NebulaArtwork>{};
  final _images = <String, ui.Image>{};
  int _owners = 0;
  late final Future<void> ready = _prepare();
  static NebulaArtwork acquire(int seed,
      {AssetBundle? bundle,
      String? directory,
      NebulaRecipe recipe = NebulaRecipe.orion}) {
    final assetBundle = directory == null ? null : bundle ?? rootBundle;
    final key = (seed, recipe, assetBundle, directory);
    final art = _cache.putIfAbsent(
        key, () => NebulaArtwork._(seed, recipe, assetBundle, directory));
    art._owners++;
    return art;
  }

  ui.Image operator [](String name) => _images[name]!;
  bool get loaded => _images.length == 4;
  Future<void> _prepare() async {
    try {
      detailProgram = await _detailProgram;
      if (_owners == 0) return;
      if (directory != null) {
        for (final name in ['gas', 'rim', 'dust', 'stars']) {
          if (_owners == 0) return;
          final data = await bundle!.load('$directory/$name.png');
          final codec =
              await ui.instantiateImageCodec(Uint8List.sublistView(data));
          try {
            _retain(name, (await codec.getNextFrame()).image);
          } finally {
            codec.dispose();
          }
        }
        return;
      }
      await Future<void>.delayed(Duration.zero);
      if (_owners == 0) return;
      final generator = NebulaGenerator(seed, recipe: recipe);
      final slice = Stopwatch()..start();
      for (var row = 0; row < generator.height; row++) {
        generator.projectRow(row);
        if (slice.elapsedMilliseconds >= 7) {
          await Future<void>.delayed(Duration.zero);
          if (_owners == 0) return;
          slice.reset();
        }
      }
      for (var row = 0; row < generator.height; row++) {
        generator.generateRow(row);
        if (slice.elapsedMilliseconds >= 7) {
          await Future<void>.delayed(Duration.zero);
          if (_owners == 0) return;
          slice.reset();
        }
      }
      final sprites = {
        'gas': generator.gas,
        'rim': generator.rim,
        'dust': generator.dust,
        'stars': generator.starAtlas()
      };
      for (final entry in sprites.entries) {
        if (_owners == 0) return;
        _retain(entry.key, await _upload(entry.value));
      }
    } catch (_) {
      _clear();
      rethrow;
    }
  }

  static Future<ui.Image> _upload(NebulaSpritePixels p) async {
    final bytes = p.rgba;
    for (var i = 0; i < bytes.length; i += 4) {
      final a = bytes[i + 3];
      if (a == 255) continue;
      for (var ch = 0; ch < 3; ch++) {
        bytes[i + ch] = (bytes[i + ch] * a + 127) ~/ 255;
      }
    }
    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(
        bytes, p.width, p.height, ui.PixelFormat.rgba8888, completer.complete);
    return completer.future;
  }

  void _retain(String name, ui.Image image) {
    if (_owners == 0) {
      image.dispose();
    } else {
      _images[name] = image;
    }
  }

  void release() {
    if (_owners == 0) throw StateError('Sprite lease already released');
    if (--_owners == 0) {
      _cache.remove((seed, recipe, bundle, directory));
      _clear();
    }
  }

  void _clear() {
    for (final im in _images.values) {
      im.dispose();
    }
    _images.clear();
  }
}
