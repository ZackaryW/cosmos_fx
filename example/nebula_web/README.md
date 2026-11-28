# Nebula web example

```sh
flutter pub get
flutter run -d chrome
```

Orion opens on baked seed 42. The arrows explore live seeds, the speed control cycles playback rates, and the round button pauses or resumes. Add `--no-web-resources-cdn` to serve the Flutter renderer locally.

Open **Customize** to change the scene.

- **Color** edits the outer gas, body, core, rim, dust and stars. Use the sliders or enter a six-digit hex color.
- **Shape** sets spread, turbulence, filaments and edge detail. Release a slider to regenerate the sprites with the current seed.
- **Crispness** has separate sliders for **Gas folds**, **Dust lanes** and **Rim**. Each runs from soft (0) through Orion (0.5) to sharp (1). Pause the animation to compare one layer at a time.
- **Layers** adjusts exposure, rim and dust strength, star density and drift while the scene runs or is paused.

Use the restore arrow next to **Nebula theme** to bring back Orion's seed, recipe, palette, layer settings and playback speed. The current play/pause state is preserved.
