# cosmos_fx

A Flutter effects engine for drawing many stars, recycling particles and driving animations from route progress. It includes a procedural Orion nebula you can use as a full-screen background or compose from individual gas, rim, dust and star layers.

Requires Flutter 3.27.0 or later and Dart 3.6 or later in the Dart 3 series.

## Get started

```sh
flutter pub add cosmos_fx
```

Run this as your app's `main.dart` to see the default nebula. It generates its own artwork from seed 42.

```dart
import 'package:cosmos_fx/scenes.dart';
import 'package:flutter/widgets.dart';

void main() => runApp(const NebulaScene());
```

Import `package:cosmos_fx/engine.dart` for the reusable engine APIs below. Import `package:cosmos_fx/scenes.dart` for the nebula widget, theme and layer manager.

## Pool particles

Use `ParticlePool<T>` for finite particles. Supply a positive lifetime on emission and call `advance(delta)` to recycle expired slots. For an effect with its own lifetime rules, `ParticleSlotPool<T>` provides the same bounded storage. Call `releaseWhere` when the effect decides which particles have expired. Both pools recycle the oldest active particle at capacity and preserve the order of survivors.

## Draw a star field

Allocate a `StarSpriteBatch` for the maximum number of visible sprites and trails. Each frame, call `clear()`, add stars with `star(center, radius, argb)` and optional trails with `trail(tail, head, width, argb)`, then call `draw(canvas)`. Fields share one small atlas. Its soft points and diffraction spikes use the same profiles as the nebula star generator.

## Use a layer as a route transition

Import `package:cosmos_fx/engine.dart` and pass a fresh layer factory to `effectRoute<T>`.
For example, given a destination builder and a flight layer supplied by your app:

```dart
final result = await Navigator.of(context).push(
  effectRoute<String>(
    destination: buildDestination,
    createLayer: () => FlightLayer(seed: 42),
    duration: const Duration(milliseconds: 2400),
  ),
);
```

Flutter drives the transition. Implement `FxLayer.sample` to map zero through one second to the effect's pose. Returning through the same progress retraces the effect, including when a push is interrupted. Set `reverseDuration` to give the return trip its own duration. Set `respectReducedMotion: true` to settle immediately when the system disables animations, or supply `tapToFinishWithin` to let a tap shorten the remaining flight.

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

## Manage a scene stack

Pass a `NebulaSceneManager` to `NebulaScene(manager: manager)` to edit the back-to-front layer list during playback or on a held frame. The default stack contains outer gas, body gas, core, rim, dust and stars. Use `NebulaSceneManager([])` to start empty. Choose a compatible base with `manager.add(NebulaLayerKind.rim, baseAsset: NebulaBaseAsset.diffuseEdge)`. Each base samples the current seed.

```dart
final manager = NebulaSceneManager();
final secondRim = manager.duplicate('rim');
manager.update(secondRim.copyWith(
  offset: const Offset(.12, -.04),
  scale: .85,
  opacity: .6,
  tint: const Color(0xff57caff),
  crispness: .9,
));
manager.move(secondRim.id, 3);
```

The manager supports adding, duplicating, moving, hiding, editing and removing any layer by ID. Positions are fractions of the viewport. Cloud instances share the scene's seeded artwork. Each star layer has a reproducible field keyed by its ID. Consecutive outer, body and core emission channels with compatible transforms and crispness can share one mesh draw. Layer color and crispness inherit the theme until overridden. Keep the manager in the owning widget's state and dispose it with that state.

## Bake a preset

From the repository root, run the following to reproduce the example's default.

```sh
dart run tool/bake_nebula.dart 42 example/nebula_web/assets/presets/v2/42
```

The command accepts optional spread (0.65–1.5), turbulence (0–2), filaments (0–2) and edge detail (0–2), in that order. For example, append `1.15 1 1 1.4` to bake the shape used above. Declare the output directory in the app's Flutter assets and pass its seed and directory through `NebulaScene.bakedSeeds`. For a custom shape, set `bakedRecipe` to the recipe used by the baker. Unlisted seeds and other recipes synthesize on demand.

The four PNGs for Orion total about 2.68 MiB. Loading them skips noise generation and its temporary buffers. Both paths use about 13.53 MiB for the four decoded RGBA textures before renderer overhead. Non-neutral gas crispness adds about 6 MiB per filtered gas pass. Non-neutral dust crispness adds about 1.5 MiB per filtered dust layer. Returning a layer to 0.5 releases its filtered image. The scene shares active textures for matching seeds and recipes and releases them after their last user.

## Run and verify

The nebula web demo opens with Orion. Use its collapsible inspector to edit the palette, reorder layers or tune their motion. After the first Pages deployment, you can open the [demo in your browser](https://zackaryw.github.io/cosmos_fx/).

To run it from a checkout, use:

```sh
cd example/nebula_web
flutter pub get
flutter run -d chrome
```

Run `flutter analyze`, `flutter test` and `dart run tool/test_web.dart` from the repository root. The web test launcher stages the example preset and the locally installed CanvasKit renderer for Chrome.

To inspect particle slot reuse, run the same Chrome commands from `example/extend_engine`.
