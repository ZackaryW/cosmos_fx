import 'dart:math' as math;
import 'dart:typed_data';

/// Deterministic on both Dart VM and JavaScript (all products fit in 53 bits).
class NebulaRandom {
  NebulaRandom(int seed) : _state = 1 + seed % 2147483646 {
    for (var i = 0; i < 5; i++) {
      next();
    }
  }
  int _state;
  double next() {
    _state = _state * 16807 % 2147483647;
    return _state / 2147483647;
  }
}

double _smooth(double x) {
  final t = x.clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// A periodic field of layered value noise. All sprites sample the same field
/// so a bright shock front follows the edge of its own emission cloud.
class _Turbulence {
  final _field = Float32List(256 * 256);
  _Turbulence(NebulaRandom random) {
    final lattice = Float32List.fromList(
        List.generate(256 * 256, (_) => random.next() * 2 - 1));
    for (var y = 0; y < 256; y++) {
      for (var x = 0; x < 256; x++) {
        var value = 0.0, weight = .55;
        for (var cell = 32; cell >= 1; cell ~/= 2) {
          final period = 256 ~/ cell, mask = period - 1;
          final ix = x ~/ cell, iy = y ~/ cell;
          final u = _smooth((x % cell) / cell), v = _smooth((y % cell) / cell);
          // A different block of random coefficients for each octave.
          final row = ((iy + period) & 255) * 256;
          final nextRow = ((((iy + 1) & mask) + period) & 255) * 256;
          final j = (ix + period) & 255, k = (((ix + 1) & mask) + period) & 255;
          final a = lattice[row + j], b = lattice[nextRow + j];
          value += weight *
              ((a + (lattice[row + k] - a) * u) * (1 - v) +
                  (b + (lattice[nextRow + k] - b) * u) * v);
          weight *= .55;
        }
        _field[y * 256 + x] = value;
      }
    }
  }
  double at(double x, double y) {
    final i = x.floor(), j = y.floor();
    final a = (j & 255) * 256, b = ((j + 1) & 255) * 256;
    final p = i & 255, q = (i + 1) & 255, u = x - i, v = y - j;
    return (_field[a + p] * (1 - u) + _field[a + q] * u) * (1 - v) +
        (_field[b + p] * (1 - u) + _field[b + q] * u) * v;
  }
}

class NebulaSpritePixels {
  NebulaSpritePixels(this.width, this.height)
      : rgba = Uint8List(width * height * 4);
  final int width, height;
  final Uint8List rgba;

  void set(int index, double r, double g, double b, [double alpha = 1]) {
    // Straight alpha for lossless persistence; premultiply once on live upload.
    final a = alpha.clamp(0.0, 1.0) * 255;
    rgba[index] = (r.clamp(0.0, 1.0) * 255).round();
    rgba[index + 1] = (g.clamp(0.0, 1.0) * 255).round();
    rgba[index + 2] = (b.clamp(0.0, 1.0) * 255).round();
    rgba[index + 3] = a.round();
  }
}

/// Seed-generation controls. The named Orion recipe is also the bake default.
class NebulaRecipe {
  const NebulaRecipe(
      {this.spread = 1.0,
      this.turbulence = 1.0,
      this.filaments = 1.0,
      this.edgeDetail = 1.0})
      : assert(spread >= .65 && spread <= 1.5),
        assert(turbulence >= 0 && turbulence <= 2),
        assert(filaments >= 0 && filaments <= 2),
        assert(edgeDetail >= 0 && edgeDetail <= 2);
  static const orion = NebulaRecipe();
  final double spread, turbulence, filaments, edgeDetail;
  @override
  bool operator ==(Object other) =>
      other is NebulaRecipe &&
      spread == other.spread &&
      turbulence == other.turbulence &&
      filaments == other.filaments &&
      edgeDetail == other.edgeDetail;
  @override
  int get hashCode => Object.hash(spread, turbulence, filaments, edgeDetail);
}

/// Bakes a seed's sprites on demand. Only deformation and twinkle run per frame.
class NebulaGenerator {
  NebulaGenerator(int seed,
      {this.width = 1536, this.height = 1024, this.recipe = NebulaRecipe.orion})
      : random = NebulaRandom(seed) {
    noise = _Turbulence(random);
    final angle = (random.next() - .5) * 1.45;
    cosine = math.cos(angle);
    sine = math.sin(angle);
    stretch = .83 + .26 * random.next();
    offset = (random.next() - .5) * .32;
    coreX = -.26 + .48 * random.next();
    coreY = (random.next() - .5) * .40;
    hue = random.next();
    lanePhase = random.next() * 6.28;
  }
  final int width, height;
  final NebulaRecipe recipe;
  final NebulaRandom random;
  late final _sheets = Float32List(width * height);
  late final _Turbulence noise;
  late final double cosine, sine, stretch, offset, coreX, coreY, hue, lanePhase;
  late final gas = NebulaSpritePixels(width, height),
      rim = NebulaSpritePixels(width, height),
      dust = NebulaSpritePixels(width ~/ 2, height ~/ 2);

  /// Project three turbulent gas sheets into one optical-depth field.
  /// Where a sheet folds along the line of sight its samples accumulate into
  /// a filament. Bilinear splatting preserves the narrow illuminated edges.
  void projectRow(int y) {
    final v = (y + .5) / height;
    for (var x = 0; x < width; x++) {
      final u = (x + .5) / width;
      for (var sheet = 0; sheet < 3; sheet++) {
        final q = sheet * 73.7 + lanePhase * 7;
        final a = noise.at(72 * u + q, 91 * v + 13);
        final b = noise.at(81 * u - 28, 84 * v + q);
        final xx = 110 * u + 29 * a + q, yy = 132 * v + 36 * b - q;
        final n = noise.at(xx, yy);
        final m = noise.at(xx + 65, yy + 61);
        final small = noise.at(xx * 2.7 + 22 * n, yy * 2.2 - 16 * m);
        final phase = 3.1 * u + 2.9 * v + sheet * 1.8 + lanePhase;
        final amplitude = .105 * recipe.turbulence;
        final sx = x +
            width *
                amplitude *
                (.49 * a + .58 * n + .12 * small + .26 * math.sin(phase));
        final sy = y +
            height *
                amplitude *
                (.61 * b + .70 * m + .13 * small + .32 * math.cos(phase));
        final ix = sx.floor(), iy = sy.floor();
        if (ix < 0 || ix >= width - 1 || iy < 0 || iy >= height - 1) continue;
        final fx = sx - ix, fy = sy - iy, i = iy * width + ix;
        final weight = (.48 + .45 * _smooth(.52 + n)) * (1 - .16 * sheet);
        _sheets[i] += weight * (1 - fx) * (1 - fy);
        _sheets[i + 1] += weight * fx * (1 - fy);
        _sheets[i + width] += weight * (1 - fx) * fy;
        _sheets[i + width + 1] += weight * fx * fy;
      }
    }
  }

  void generateRow(int y) {
    final py = 2 * (y + .5) / height - 1;
    for (var x = 0; x < width; x++) {
      final px = (2 * (x + .5) / width - 1) * 1.48;
      final u = (cosine * px + sine * py - offset) / (stretch * recipe.spread);
      final v = (-sine * px + cosine * py) / recipe.spread;
      final wx = noise.at(u * 59 + 17, v * 59 + 90),
          wy = noise.at(u * 64 + 180, v * 64 + 28);
      final warpX = u + .29 * wx * recipe.turbulence,
          warpY = v + .31 * wy * recipe.turbulence;
      final billow = noise.at(112 * warpX + 73, 105 * warpY + 96);
      final fine =
          noise.at(270 * warpX + 74 * billow, 280 * warpY - 54 * billow);
      final grain = noise.at(820 * u + 51 * fine, 820 * v + 56 * fine);
      final r2 = warpX * warpX * .72 + warpY * warpY * 1.52;
      final radius = math.sqrt(r2);
      final shell = radius + .20 * billow + .082 * fine + .023 * grain;
      final dx = warpX - coreX + .25, dy = warpY - coreY;
      final core = math.exp(-5 * dx * dx - 7 * dy * dy);
      final knots = math.exp(-29 * (dx + .09 * fine) * (dx + .09 * fine) -
          29 * (dy + .12 * billow) * (dy + .12 * billow));
      final envelope = math.exp(-1.32 * r2);
      final veil = _smooth((1.85 - shell) * 1.45);
      final fuel = _smooth(.60 + .83 * billow + .34 * fine + .09 * grain);
      final i = y * width + x;
      final s0 = _sheets[i];
      final near = (x > 0 && x < width - 1 && y > 0 && y < height - 1)
          ? (.4 * s0 +
              .15 *
                  (_sheets[i - 1] +
                      _sheets[i + 1] +
                      _sheets[i - width] +
                      _sheets[i + width]))
          : s0;
      final threads = (1 - math.exp(-.34 * near)) * recipe.filaments;
      final crest = near / (4.5 + near) * recipe.filaments;
      // Layers of different optical depth share an irregular cavity.
      // Its bright near wall hides part of the softer emission behind it.
      final cx = warpX - .28 + .13 * billow;
      final cy = warpY + .11 + .09 * fine;
      final cavity = math.sqrt(.70 * cx * cx + 1.46 * cy * cy) +
          .15 * billow +
          .070 * fine +
          .022 * grain;
      final innerWall = math.exp(-8.5 * (cavity - .54).abs());
      final hollow = _smooth((.61 - cavity) * 3.8);
      final folds = .5 + .5 * math.cos(31 * cavity + 2.6 * billow + 1.5 * fine);
      final lace =
          folds * folds * (.48 + .65 * threads + .3 * fine) * recipe.filaments;
      // A hot skin on the near face of each fold has a narrow lip and a
      // wider shadow. Use the same fine displacement on both sides.
      final small =
          noise.at(1520 * warpX + 33 * grain, 1730 * warpY - 27 * grain);
      final micro = noise.at(3670 * u - 43 * small, 3180 * v + 33 * small);
      final face = cavity + .020 * grain + .009 * small + .004 * micro;
      final edgeA = face - .548;
      final edgeB = face + .16 * wx - .79;
      final edgeC = face - .14 * wy - .365;
      double lip(double distance) =>
          math.exp(-105 * distance.abs()) -
          .46 * math.exp(-34 * (distance + .023).abs());
      final sideLight = _smooth(.64 + .78 * fine + .38 * grain);
      final lipLight = recipe.edgeDetail *
          sideLight *
          (lip(edgeA) + .68 * lip(edgeB) + .46 * lip(edgeC));
      final etched = recipe.edgeDetail *
          (.22 * grain + .17 * small + .075 * micro) *
          (.23 * envelope + .72 * innerWall + .25 * core);
      final gasBody =
          envelope * (.08 + .92 * fuel + .14 * threads) * (1 - .54 * hollow) +
              innerWall * (.26 + .37 * lace) +
              .25 * lipLight +
              etched;
      final atmosphere = math.exp(-3.4 * (radius - .89) * (radius - .89));
      final cool = atmosphere *
          (.06 + .34 * fuel + .17 * crest + .19 * lace) *
          (.27 + .95 * _smooth(.41 + wy - .37 * warpY));
      final lit = core * (.18 + .79 * fuel + .14 * threads + .14 * lace) +
          knots * (.33 + .15 * fine) +
          (.21 + .14 * core) * lipLight +
          .48 * etched;
      final idx = i * 4;
      final outerFade = .06 + .94 * veil;
      gas.set(
          idx, cool * outerFade, gasBody * .88 * outerFade, lit * outerFade, 1);
      final shock = math.exp(-13 * (shell - .96).abs());
      final arc = _smooth(.49 + .91 * wy + .40 * fine - .45 * warpY);
      final emission = shock * arc * (.14 + .35 * threads + .53 * lace) +
          .12 * innerWall * crest +
          .37 * shock * arc * recipe.edgeDetail * sideLight;
      // Store three optical profiles in one texture. They share the same
      // shock front so interpolation never shifts the large-scale cloud.
      final front = radius +
          .15 * billow +
          .055 * fine +
          .017 * grain +
          .007 * small -
          .96;
      final branch = front + .040 + .068 * fine + .018 * grain;
      final light = _smooth(.54 + .78 * wy - .38 * warpY + .25 * fine);
      final spine = math.exp(-145 * front.abs());
      final forkLight = math.exp(-110 * branch.abs()) *
          _smooth(.28 + .88 * fine + .41 * grain);
      final veins = math.exp(-100 * (front - .09 * billow - .026 * fine).abs());
      final filigree = math.exp(-7 * front.abs()) *
          crest *
          crest *
          (.10 + .40 * sideLight) *
          recipe.filaments;
      final sharp = light *
              (1.72 * spine +
                  1.04 * forkLight +
                  .62 * veins * sideLight +
                  filigree) +
          .16 * innerWall * math.exp(-120 * edgeA.abs()) * sideLight;
      final diffuse = math.exp(-6.2 * (shell - .96).abs()) *
          arc *
          (.17 + .26 * threads + .15 * lace);
      rim.set(idx, emission, sharp, diffuse);
      if (x.isOdd || y.isOdd) continue;
      final halfIndex = ((y ~/ 2) * dust.width + x ~/ 2) * 4;
      // A tapering dust plume crosses the hottest area from only one side.
      final line =
          dy - .45 * dx - .13 * math.sin(3.9 * dx + lanePhase) - .16 * wx;
      final lane = math.exp(-9.5 * (line + .17 * billow + .07 * fine).abs());
      final fork = math
          .exp(-18 * (line + .36 * dx + .26 * billow + .08 * fine + .12).abs());
      final column = (lane + .66 * fork) *
          _smooth(.82 - .98 * dx) *
          (.42 + .94 * _smooth(.52 + .8 * fine + .4 * billow));
      dust.set(
          halfIndex,
          .065,
          .032,
          .068,
          (1 - math.exp(-1.8 * column)) *
              envelope *
              (.65 + .33 * _smooth(.48 + grain + .45 * small)));
    }
  }

  NebulaSpritePixels starAtlas() {
    final result = NebulaSpritePixels(128, 64);
    final angle = (lanePhase - 3) * .10,
        c = math.cos(angle),
        s = math.sin(angle);
    for (var y = 0; y < 64; y++) {
      for (var x = 0; x < 128; x++) {
        final dx = (x % 64) - 31.5,
            dy = y - 31.5,
            r = math.sqrt(dx * dx + dy * dy);
        var glow =
            math.exp(-r * r / 7) + .48 * math.exp(-r * r / (35 + 25 * hue));
        if (x >= 64) {
          final a = (c * dx + s * dy).abs(), b = (c * dy - s * dx).abs();
          glow +=
              .9 * (math.exp(-a / 1.1 - b / 10) + math.exp(-b / 1.1 - a / 10));
        }
        result.set((y * 128 + x) * 4, 1, 1, 1, glow * _smooth((32 - r) / 4));
      }
    }
    return result;
  }
}
