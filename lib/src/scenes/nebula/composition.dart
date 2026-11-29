import 'dart:ui';

import '../../../engine.dart';
import 'artwork.dart';
import 'base_asset.dart';
import 'layers.dart';
import 'manager.dart';
import 'motion.dart';
import 'theme.dart';

class _Pass {
  _Pass(this.spec, this.renderer);
  NebulaLayer spec;
  final FxLayer renderer;
  void dispose() {
    final layer = renderer;
    if (layer is CloudLayer) layer.dispose();
  }
}

/// Reconciles logical layers against one artwork lease and playback timeline.
class NebulaComposition extends FxLayer {
  NebulaComposition(this.art, this.seed,
      {NebulaPhase? timeline, NebulaMotionTimeline? motionTimeline})
      : motion = motionTimeline ?? NebulaMotionTimeline(),
        phase = timeline ?? NebulaPhase() {
    scene = FxScene([this]);
  }
  final NebulaArtwork art;
  final int seed;
  final NebulaPhase phase;
  final NebulaMotionTimeline motion;
  late final FxScene scene;
  Map<String, _Pass> _passes = {};

  FxLayer rendererFor(String id) => _passes[id]!.renderer;

  // The original Orion field uses the scene seed. Other star fields derive
  // repeatable positions from their ID, independent of their stack index.
  int _starSeed(String id) {
    if (id == 'stars') return seed;
    var hash = seed % 2147483647;
    for (final unit in id.codeUnits) {
      hash = (hash * 31 + unit) % 2147483647;
    }
    return hash;
  }

  FxLayer _create(NebulaLayer spec) {
    if (spec.kind == NebulaLayerKind.stars) {
      return StarLayer(
          phase, art['stars'], _starSeed(spec.id), 0, const Color(0xffffffff));
    }
    final pass = switch (spec.kind) {
      NebulaLayerKind.rim => CloudPass.rim,
      NebulaLayerKind.dust => CloudPass.dust,
      _ => CloudPass.gas,
    };
    return CloudLayer(phase, art[pass.name], pass, const Color(0xffffffff),
        detailProgram: art.detailProgram);
  }

  void configure(List<NebulaLayer> layers, NebulaTheme theme,
      NebulaPalette palette, double density) {
    final now = phase.at(scene.position.inMicroseconds / 1e6);
    motion.flow.configure(now, .11 * theme.driftSpeed, theme.loopSeconds);
    final ids = layers.map((layer) => layer.id).toSet();
    motion.local.removeWhere((id, _) => !ids.contains(id));
    for (final layer in layers) {
      final stars = layer.kind == NebulaLayerKind.stars;
      final base = stars ? .62 : .17;
      final rate = stars ? layer.twinkleRate : layer.localSpeed;
      final wave =
          motion.local.putIfAbsent(layer.id, () => MotionOscillator(base));
      wave.configure(now, base * rate, theme.loopSeconds);
    }
    final visible = layers.where((l) => l.visible && l.opacity > 0).toList();
    final next = <String, _Pass>{};
    for (var i = 0; i < visible.length; i++) {
      final spec = visible[i];
      var entry = _passes.remove(spec.id);
      if (entry == null || entry.spec.kind != spec.kind) {
        entry?.dispose();
        entry = _Pass(spec, _create(spec));
      }
      entry.spec = spec;
      next[spec.id] = entry;
      final renderer = entry.renderer;
      if (renderer is StarLayer) {
        renderer.twinkle = motion.local[spec.id]!;
        renderer.twinkleStrength = spec.twinkleStrength;
        final tint = spec.tint ?? palette.stars;
        renderer.tint = tint.withValues(alpha: tint.a * spec.opacity);
        renderer.density = spec.baseAsset == NebulaBaseAsset.denseField
            ? (density * 1.55).clamp(0.0, 1.0)
            : density;
        continue;
      }
      final cloud = renderer as CloudLayer;
      cloud.configureMotion(motion.flow, motion.local[spec.id]!, theme.motion,
          spec.localDrift, spec.followSceneFlow);
      switch (cloud.pass) {
        case CloudPass.dust:
          cloud.setDustMask(spec.tint ?? palette.dust,
              thin: spec.baseAsset == NebulaBaseAsset.thinDust);
          cloud.setOpacity(spec.opacity * theme.dustStrength);
          cloud.setFoldCrispness(spec.crispness ?? theme.dustCrispness);
        case CloudPass.rim:
          final detail = spec.crispness ?? theme.rimCrispness;
          final profile = switch (spec.baseAsset) {
            NebulaBaseAsset.broadEmission => detail * .65,
            NebulaBaseAsset.diffuseEdge => detail * .32,
            _ => detail,
          };
          cloud.setRimProfile(spec.tint ?? palette.rim, profile,
              packed: art['rim'].width == art['gas'].width);
          cloud.setOpacity(spec.opacity * theme.rimStrength);
        case CloudPass.gas:
          final detail = spec.crispness ?? theme.gasCrispness;
          final grad = palette.gradient;
          final weights = <NebulaLayerKind, Color>{};
          var member = spec;
          while (true) {
            final tint = member.tint ??
                (switch (member.kind) {
                  NebulaLayerKind.outer => grad.outer,
                  NebulaLayerKind.body => grad.body,
                  _ => grad.core,
                });
            final strength = member.opacity * (member.tint?.a ?? 1);
            weights[member.kind] = Color.from(
                alpha: 1,
                red: tint.r * strength,
                green: tint.g * strength,
                blue: tint.b * strength);
            if (i + 1 == visible.length) break;
            final nextLayer = visible[i + 1];
            if (spec.baseAsset != spec.kind.bases.first ||
                !nextLayer.kind.isGas ||
                nextLayer.baseAsset != nextLayer.kind.bases.first ||
                weights.containsKey(nextLayer.kind) ||
                nextLayer.followSceneFlow != spec.followSceneFlow ||
                spec.localDrift != 0 ||
                nextLayer.localDrift != 0 ||
                nextLayer.offset != spec.offset ||
                nextLayer.scale != spec.scale ||
                (nextLayer.crispness ?? theme.gasCrispness) != detail) break;
            member = visible[++i];
          }
          const black = Color(0xff000000);
          // Alternative gas bases mix two channels from the same seed.
          final base = spec.baseAsset;
          if (base == NebulaBaseAsset.diffuseHalo ||
              base == NebulaBaseAsset.foldedEmission ||
              base == NebulaBaseAsset.softCore) {
            final secondary = base == NebulaBaseAsset.foldedEmission
                ? NebulaLayerKind.core
                : NebulaLayerKind.body;
            final fraction = base == NebulaBaseAsset.softCore ? .48 : .32;
            final tint = weights[spec.kind]!;
            weights[secondary] = Color.lerp(black, tint, fraction)!;
            weights[spec.kind] = Color.lerp(tint, black, fraction)!;
          }
          cloud.setGradient(
              NebulaGradient(
                  outer: weights[NebulaLayerKind.outer] ?? black,
                  body: weights[NebulaLayerKind.body] ?? black,
                  core: weights[NebulaLayerKind.core] ?? black),
              palette.gas,
              theme.exposure);
          cloud.setEmissionBlend(
              next.length == 1 && spec.offset == Offset.zero && spec.scale == 1
                  ? BlendMode.srcOver
                  : BlendMode.plus);
          cloud.setFoldCrispness(detail);
      }
    }
    for (final entry in _passes.values) {
      entry.dispose();
    }
    _passes = next;
    sample(scene.position);
    scene.invalidate();
  }

  @override
  bool get animating => _passes.isNotEmpty;
  @override
  void sample(Duration position) {
    for (final entry in _passes.values) {
      entry.renderer.sample(position);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final entry in _passes.values) {
      final spec = entry.spec;
      canvas.save();
      try {
        canvas.translate((spec.offset.dx + (1 - spec.scale) / 2) * size.width,
            (spec.offset.dy + (1 - spec.scale) / 2) * size.height);
        canvas.scale(spec.scale);
        entry.renderer.paint(canvas, size);
      } finally {
        canvas.restore();
      }
    }
  }

  void dispose() {
    scene.dispose();
    for (final pass in _passes.values) {
      pass.dispose();
    }
  }
}
