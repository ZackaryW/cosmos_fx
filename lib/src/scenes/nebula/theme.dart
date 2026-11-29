import '../../engine/flutter/scene_view.dart' show FxTabReturn;
import 'generator.dart';
import 'layers.dart';

/// Orion is a repeatable starting point. Shape edits prepare new sprite
/// fields. Layer strengths, colors, density and motion are playback settings.
class NebulaTheme {
  const NebulaTheme(
      {this.seed = 42,
      this.recipe = NebulaRecipe.orion,
      this.palette = const NebulaPalette(),
      this.exposure = 1,
      this.crispness = .5,
      double? gasCrispness,
      double? dustCrispness,
      double? rimCrispness,
      this.rimStrength = 1,
      this.dustStrength = .94,
      this.motion = 1,
      this.driftSpeed = 1,
      this.loopSeconds = 0,
      this.tabReturn = FxTabReturn.resume,
      this.density = .64,
      this.speed = 1})
      : gasCrispness = gasCrispness ?? crispness,
        dustCrispness = dustCrispness ?? crispness,
        rimCrispness = rimCrispness ?? crispness,
        assert(gasCrispness == null || gasCrispness >= 0 && gasCrispness <= 1),
        assert(
            dustCrispness == null || dustCrispness >= 0 && dustCrispness <= 1),
        assert(rimCrispness == null || rimCrispness >= 0 && rimCrispness <= 1),
        assert(exposure >= 0 && exposure <= 2.5),
        assert(crispness >= 0 && crispness <= 1),
        assert(rimStrength >= 0 && rimStrength <= 1),
        assert(dustStrength >= 0 && dustStrength <= 1),
        assert(driftSpeed >= 0 && driftSpeed <= 2),
        assert(loopSeconds >= 0 && loopSeconds < double.infinity),
        assert(motion >= 0 && motion <= 2),
        assert(density >= 0 && density <= 1),
        assert(speed >= 0 && speed < double.infinity);
  static const orion = NebulaTheme();
  final int seed;
  final NebulaRecipe recipe;
  final NebulaPalette palette;

  /// Common starting value for any layer without an explicit setting.
  final double crispness;
  final double gasCrispness, dustCrispness, rimCrispness;

  /// Zero selects continuous playback. Positive values are scene-time seconds.
  final double loopSeconds;
  final FxTabReturn tabReturn;
  final double driftSpeed;
  final double exposure, rimStrength, dustStrength, motion, density, speed;
  NebulaTheme copyWith(
          {int? seed,
          NebulaRecipe? recipe,
          NebulaPalette? palette,
          double? exposure,
          double? crispness,
          double? gasCrispness,
          double? dustCrispness,
          double? rimCrispness,
          double? rimStrength,
          double? dustStrength,
          double? motion,
          double? driftSpeed,
          double? loopSeconds,
          FxTabReturn? tabReturn,
          double? density,
          double? speed}) =>
      NebulaTheme(
          seed: seed ?? this.seed,
          recipe: recipe ?? this.recipe,
          palette: palette ?? this.palette,
          exposure: exposure ?? this.exposure,
          crispness: crispness ?? this.crispness,
          gasCrispness: gasCrispness ?? crispness ?? this.gasCrispness,
          dustCrispness: dustCrispness ?? crispness ?? this.dustCrispness,
          rimCrispness: rimCrispness ?? crispness ?? this.rimCrispness,
          rimStrength: rimStrength ?? this.rimStrength,
          dustStrength: dustStrength ?? this.dustStrength,
          driftSpeed: driftSpeed ?? this.driftSpeed,
          tabReturn: tabReturn ?? this.tabReturn,
          loopSeconds: loopSeconds ?? this.loopSeconds,
          motion: motion ?? this.motion,
          density: density ?? this.density,
          speed: speed ?? this.speed);
}
