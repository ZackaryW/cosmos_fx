import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/foundation.dart' show kIsWeb, kIsWasm;
import '../../../engine.dart';
import 'artwork.dart';

/// Three emission colors, mixed by the seed's outer, body and core weights.
class NebulaGradient {
  const NebulaGradient(
      {this.outer = const Color(0xff626bdc),
      this.body = const Color(0xffec2e70),
      this.core = const Color(0xffffe0dc)});
  final Color outer, body, core;
  ColorFilter filter(Color tint, [double exposure = 1]) => ColorFilter.matrix([
        outer.r * tint.r * exposure,
        body.r * tint.r * exposure,
        core.r * tint.r * exposure,
        0,
        0,
        outer.g * tint.g * exposure,
        body.g * tint.g * exposure,
        core.g * tint.g * exposure,
        0,
        0,
        outer.b * tint.b * exposure,
        body.b * tint.b * exposure,
        core.b * tint.b * exposure,
        0,
        0,
        0,
        0,
        0,
        1,
        0
      ]);
}

/// Independent emission gradient and layer tints.
class NebulaPalette {
  const NebulaPalette(
      {this.gas = const Color(0xffffffff),
      this.dust = const Color(0xff211526),
      this.rim = const Color(0xff7acafe),
      this.gradient = const NebulaGradient(),
      this.stars = const Color(0xffddedff)});
  final Color gas, rim, dust, stars;
  final NebulaGradient gradient;
}

class NebulaPhase {
  double _origin = 0, _time = 0, _speed = 1;
  double at(double seconds) => _origin + (seconds - _time) * _speed;
  void setRate(double seconds, double speed) {
    _origin = at(seconds);
    _time = seconds;
    _speed = speed;
  }
}

/// Positions are normalized, with a stable prefix at every density.
/// Park-Miller's 16807 multiplier stays within exact JS integer arithmetic.
class NebulaStar {
  const NebulaStar(this.x, this.y, this.phase, this.scale, this.spiked);
  final double x, y, phase, scale;
  final bool spiked;
  static List<NebulaStar> field(int seed, int count) {
    var state = 1 + seed % 2147483646;
    double next() {
      state = (state * 16807) % 2147483647;
      return state / 2147483647;
    }

    return List.generate(count, (i) {
      final x = next(), y = next(), phase = next() * math.pi * 2;
      final bright = next() > .982, luminosity = next();
      return NebulaStar(
          x,
          y,
          phase,
          bright
              ? .35 + .65 * luminosity
              : .055 + .19 * luminosity * luminosity,
          bright);
    }, growable: false);
  }
}

abstract class _TimedLayer extends FxLayer {
  _TimedLayer(this.phase);
  final NebulaPhase phase;
  double t = 0;
  @override
  void sample(Duration position) {
    t = phase.at(position.inMicroseconds / 1e6);
  }
}

enum CloudPass { gas, rim, dust }

/// A coarse, continuously warped mesh lets filaments billow locally while the
/// foreground drifts at a different rate. Texture coordinates stay in pixels.
class CloudLayer extends _TimedLayer {
  CloudLayer(super.phase, this.image, this.pass, Color tint,
      {this.detailProgram}) {
    // The JS web backend (CanvasKit) releases its input handle when the
    // shader is disposed. Keep the shared artwork's handle independent.
    final shaderImage = kIsWeb && !kIsWasm ? image.clone() : image;
    _baseShader = ImageShader(shaderImage, TileMode.clamp, TileMode.clamp,
        Float64List.fromList([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]),
        filterQuality: FilterQuality.low);
    _paint.shader = _baseShader;
    _paint.blendMode =
        pass == CloudPass.rim ? BlendMode.screen : BlendMode.srcOver;
    _paint.color =
        Color.fromRGBO(255, 255, 255, pass == CloudPass.dust ? .94 : 1);
    setTint(tint);
    for (var row = 0; row <= _rows; row++) {
      for (var col = 0; col <= _cols; col++) {
        final i = row * (_cols + 1) + col;
        _uv[2 * i] = image.width * col / _cols;
        _uv[2 * i + 1] = image.height * row / _rows;
        if (row < _rows && col < _cols) {
          final j = (row * _cols + col) * 6, below = i + _cols + 1;
          _indices.setAll(j, [i, i + 1, below, i + 1, below + 1, below]);
        }
      }
    }
  }
  static const _cols = 32, _rows = 20, _points = (_cols + 1) * (_rows + 1);
  final Image image;
  final CloudPass pass;
  final FragmentProgram? detailProgram;
  late final ImageShader _baseShader;
  ImageShader? _detailShader;
  Image? _detailImage;
  double _foldCrispness = .5;

  void setFoldCrispness(double value) {
    if (value == _foldCrispness) return;
    _foldCrispness = value;
    _paint.shader = _baseShader;
    _releaseDetail();
    if (value == .5) return;
    // Rasterize once per setting. Animated meshes then sample a regular
    // image and keep a stable snapshot of the filter's sampler and uniforms.
    final amount = 2 * value - 1;
    final width = image.width.toDouble(), height = image.height.toDouble();
    final shader = detailProgram!.fragmentShader()
      ..setImageSampler(0, image, filterQuality: FilterQuality.low)
      ..setFloat(0, width)
      ..setFloat(1, height)
      ..setFloat(2, amount > 0 ? 2.1 * amount : amount);
    final recorder = PictureRecorder();
    Canvas(recorder)
        .drawRect(Rect.fromLTWH(0, 0, width, height), Paint()..shader = shader);
    final picture = recorder.endRecording();
    try {
      final filtered = picture.toImageSync(image.width, image.height);
      _detailImage = filtered;
      final handle = kIsWeb && !kIsWasm ? filtered.clone() : filtered;
      _paint.shader = _detailShader = ImageShader(
          handle,
          TileMode.clamp,
          TileMode.clamp,
          Float64List.fromList(
              [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]),
          filterQuality: FilterQuality.low);
    } finally {
      picture.dispose();
      shader.dispose();
    }
  }

  void _releaseDetail() {
    _detailShader?.dispose();
    _detailImage?.dispose();
    _detailShader = null;
    _detailImage = null;
  }

  final Paint _paint = Paint()..isAntiAlias = false;
  final _uv = Float32List(_points * 2), _xy = Float32List(_points * 2);
  final _indices = Uint16List(_cols * _rows * 6);
  double? _meshTime;
  double _motion = 1;
  void setMotion(double value) {
    if (value != _motion) {
      _motion = value;
      _meshTime = null;
    }
  }

  void setOpacity(double value) {
    _paint.color = Color.fromRGBO(255, 255, 255, value);
  }

  Vertices? _mesh;

  @override
  bool get animating => pass == CloudPass.gas;
  void setGradient(NebulaGradient value, Color tint, [double exposure = 1]) {
    _paint.colorFilter = value.filter(tint, exposure);
  }

  void setRimProfile(Color tint, double crispness, {required bool packed}) {
    final sharp = math.max(0.0, crispness * 2 - 1);
    final soft = math.max(0.0, 1 - crispness * 2);
    final peak = math.max(tint.r, math.max(tint.g, tint.b));
    List<double> row(double channel) {
      final color = (channel - (peak - channel) * .62 * sharp).clamp(0.0, 1.0);
      if (!packed) {
        // Older monochrome bakes can tighten their existing luminance contour.
        final gain = 1 + 1.4 * sharp - .38 * soft;
        return [color * gain, 0, 0, 0, -30 * sharp * color];
      }
      return [color * (1 - sharp - soft), color * sharp, color * soft, 0, 0];
    }

    _paint.colorFilter = ColorFilter.matrix(
        [...row(tint.r), ...row(tint.g), ...row(tint.b), 0, 0, 0, tint.a, 0]);
  }

  void setTint(Color tint) {
    _paint.colorFilter = ColorFilter.mode(
        tint, pass == CloudPass.dust ? BlendMode.srcIn : BlendMode.modulate);
  }

  @override
  void paint(Canvas c, Size s) {
    if (s.isEmpty) return;
    final w = image.width.toDouble(), h = image.height.toDouble();
    if (_meshTime != t) {
      final strength = _motion *
          (switch (pass) {
            CloudPass.gas => .009,
            CloudPass.rim => .014,
            CloudPass.dust => .025
          });
      final shift = pass.index * 2.2;
      for (var i = 0; i < _uv.length; i += 2) {
        final u = _uv[i] / w, v = _uv[i + 1] / h;
        _xy[i] = _uv[i] +
            w *
                strength *
                (math.sin(5 * v + t * .23 + shift) +
                    .45 * math.sin(u * 7 - v * 4 - t * .3));
        _xy[i + 1] = _uv[i + 1] +
            h *
                strength *
                (math.cos(5 * u - t * .19 + shift) +
                    .5 * math.sin(6 * v + u * 4 + t * .27));
      }
      _mesh?.dispose();
      _mesh = Vertices.raw(VertexMode.triangles, _xy,
          textureCoordinates: _uv, indices: _indices);
      _meshTime = t;
    }
    final fit = math.max(s.width / w, s.height / h) * 1.10;
    c.translate((s.width - w * fit) / 2, (s.height - h * fit) / 2);
    c.scale(fit);
    c.drawVertices(_mesh!, BlendMode.srcOver, _paint);
  }

  void dispose() {
    _mesh?.dispose();
    _releaseDetail();
    _baseShader.dispose();
  }
}

class StarLayer extends _TimedLayer {
  StarLayer(super.phase, this.atlas, int seed, this.density, this.tint)
      : stars = NebulaStar.field(seed, maxCount);
  static const maxCount = 1800;
  static const _point = Rect.fromLTWH(0, 0, 64, 64),
      _spike = Rect.fromLTWH(64, 0, 64, 64);
  final Image atlas;
  List<NebulaStar> stars;
  double density;
  Color tint;
  final _batch = SpriteBatch(maxCount);
  final _paint = Paint()..filterQuality = FilterQuality.low;
  @override
  void paint(Canvas canvas, Size size) {
    final n = (density * maxCount).round();
    final rgb = tint.toARGB32() & 0xffffff;
    _batch.clear();
    for (var i = 0; i < n; i++) {
      final star = stars[i];
      final pulse = .72 + .28 * math.sin(t * (.55 + star.scale) + star.phase);
      final scale = star.scale * (.92 + .08 * pulse);
      final alpha = (255 * tint.a * pulse * (star.spiked ? 1 : .88)).round();
      _batch.add(star.spiked ? _spike : _point,
          x: star.x * size.width - 32 * scale,
          y: star.y * size.height - 32 * scale,
          scos: scale,
          color: (alpha << 24) | rgb);
    }
    _batch.draw(canvas, atlas, _paint);
  }
}

class NebulaComposition {
  NebulaComposition(
      NebulaArtwork art, int seed, double density, NebulaPalette palette,
      {NebulaPhase? timeline})
      : phase = timeline ?? NebulaPhase() {
    gas = CloudLayer(phase, art['gas'], CloudPass.gas, palette.gas,
        detailProgram: art.detailProgram)
      ..setGradient(palette.gradient, palette.gas);
    rim = CloudLayer(phase, art['rim'], CloudPass.rim, palette.rim);
    dust = CloudLayer(phase, art['dust'], CloudPass.dust, palette.dust,
        detailProgram: art.detailProgram);
    setCrispness(palette.rim, gas: .5, dust: .5, rim: .5);
    stars = StarLayer(phase, art['stars'], seed, density, palette.stars);
    scene = FxScene([gas, rim, dust, stars]);
  }
  void setCrispness(Color tint,
      {required double gas, required double dust, required double rim}) {
    this.gas.setFoldCrispness(gas);
    this.dust.setFoldCrispness(dust);
    this.rim.setRimProfile(tint, rim,
        packed: this.rim.image.width == this.gas.image.width);
  }

  final NebulaPhase phase;
  late final CloudLayer gas, rim, dust;
  late final StarLayer stars;
  late final FxScene scene;
  void dispose() {
    scene.dispose();
    gas.dispose();
    rim.dispose();
    dust.dispose();
  }
}
