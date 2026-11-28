# cosmos_fx

A Flutter effects engine with a procedural Orion nebula. Use `package:cosmos_fx/engine.dart` to compose layers, sample keyframes, reuse particle slots and batch sprites. Use `package:cosmos_fx/scenes.dart` for the ready-to-run scene.

## Display a nebula

Place `const NebulaScene()` in a bounded widget. It starts with `NebulaTheme.orion`, seed 42. To customize it, pass a theme derived from Orion.

```dart
import 'package:cosmos_fx/scenes.dart';
import 'package:flutter/widgets.dart';

final coolNebula = NebulaTheme.orion.copyWith(
  seed: 73,
  recipe: const NebulaRecipe(spread: 1.15, edgeDetail: 1.4),
  palette: const NebulaPalette(
    gradient: NebulaGradient(
      outer: Color(0xff182a55),
      body: Color(0xff189dba),
      core: Color(0xfff1fff8),
    ),
  ),
  gasCrispness: .8,
  dustCrispness: .35,
  rimCrispness: .9,
  dustStrength: .75,
  density: .4,
);

Widget buildNebula() => NebulaScene(theme: coolNebula);
```

Seed, spread, turbulence, filaments and edge detail determine the sprite shapes. Changing one prepares a new set and keeps the previous cloud visible until the replacement is ready. The emission colors, gas tint, rim, dust, stars, exposure, layer strengths, star density, drift and playback speed can change while the scene is mounted. Color edits also work while paused. Set `gasCrispness`, `dustCrispness` and `rimCrispness` independently from 0 to 1. Orion uses 0.5 for each. The optional `crispness` argument sets a common value, and explicit layer values override it. Changes apply to the current frame. Gas and dust each cache their own filtered sprite until their setting changes. Older half-resolution monochrome rim bakes use a contrast adjustment until rebaked.

## Bake a preset

From the repository root, run the following to reproduce the example's default.

```sh
dart run tool/bake_nebula.dart 42 example/nebula_web/assets/presets/v2/42
```

The command accepts optional spread (0.65–1.5), turbulence (0–2), filaments (0–2) and edge detail (0–2), in that order. For example, append `1.15 1 1 1.4` to bake the shape used above. Declare the output directory in the app's Flutter assets and pass its seed and directory through `NebulaScene.bakedSeeds`. For a custom shape, set `bakedRecipe` to the recipe used by the baker. Unlisted seeds and other recipes synthesize on demand.

The four PNGs for Orion total about 2.68 MiB. Loading them skips noise generation and its temporary buffers. Both paths use about 13.53 MiB for the four decoded RGBA textures before renderer overhead. Non-neutral gas crispness adds about 6 MiB per scene. Non-neutral dust crispness adds about 1.5 MiB. Returning a layer to 0.5 releases its filtered image. The scene shares active textures for matching seeds and recipes and releases them after their last user.

## Run and verify

```sh
cd example/nebula_web
flutter pub get
flutter run -d chrome
```

Run `flutter analyze`, `flutter test` and `dart run tool/test_web.dart` from the repository root. The web test launcher stages the example preset and the locally installed CanvasKit renderer for Chrome.
