# Nebula web example

```sh
flutter pub get
flutter run -d chrome
```

Orion starts at seed 42 using baked sprites. The nebula fills the viewport. Collapse the inspector with its upper-right arrow and select **Controls** to reopen it at the same tab.

In **Layers**, the top row draws in front. Drag its handle or use the arrows in an expanded row to reorder any instance. **Add layer** opens a type picker, then a compatible base asset picker. The new instance opens at the top of the stack. Expand a row to change its base asset, opacity, tint, placement and cloud crispness, or to duplicate or remove it. The eye toggles visibility.

In **Scene**, adjust the seed, playback rate and pause state. Expand **Color** for the six theme colors, **Shape** for spread, turbulence, filaments and edge detail, **Crispness** for gas, dust and rim detail, or **Light and density** for exposure, strengths and density. Release a shape slider to regenerate sprites for the current seed. Local tint and crispness overrides remain independent.

**Restore Orion defaults** resets the stack, seed, palette, recipe and speed while preserving the play/pause state. Add `--no-web-resources-cdn` to the launch command to serve the Flutter renderer locally.

In **Scene → Motion**, drift amount sets the extent of all cloud movement, and drift speed sets the tempo of the shared flow. Orion keeps the bright center quiet and moves the rim with the surrounding gas. Each cloud row has **Motion** controls for following this flow and adding its own drift. Each star row has **Twinkle** strength and rate. Set strength to zero for steady stars.

Playback is continuous by default. Choose a 30, 60, 120 or 240 second loop to make the whole scene repeat seamlessly. Durations use scene time, so 2× plays a loop in half the wall-clock time. Loop mode fits each moving oscillator to whole cycles, so nearby rate settings can produce the same tempo. The public theme accepts other positive loop durations.

When returning to a hidden tab, Orion resumes from its last frame. Choose **Catch up to elapsed time** to include the time away. Explicit pause takes precedence.

## Deploy to GitHub Pages

In the repository's **Settings → Pages**, select **GitHub Actions** as the source. A push to `main` or a manual run of **Deploy nebula demo to Pages** builds this example for the repository's Pages base path. The `github-pages` deployment shows the live URL.
