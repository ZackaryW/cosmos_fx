# Sparkle pool

From this directory, run:

```sh
flutter pub get
flutter run -d chrome
```

Drag a long stroke across the canvas to fill the 24 slots. At capacity, the newest sparkles replace the oldest. Stop for two seconds: **Active** drops to zero, while **Allocated** stays at 24 and the host ticker goes idle. Draw a short second stroke to see the retained slots light up again. A fresh page starts with zero allocated slots.

Each cell represents one actual slot. Filled cells are active, gold outlines are allocated and available for reuse, and muted outlines have never been allocated.

The example uses the public Cosmos engine import. `sparkle_layer.dart` owns emission spacing, the bounded particle pool and the sprite batch. `sparkle_sprite.dart` prepares the star texture once at startup. `pool_meter.dart` displays the counts from that same pool. To serve the Flutter web renderer locally, add `--no-web-resources-cdn` to the launch command.
