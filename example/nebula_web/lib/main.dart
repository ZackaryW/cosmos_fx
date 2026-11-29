import 'package:cosmos_fx/scenes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'scene_inspector.dart';
import 'scene_controls.dart';
import 'playback_controls.dart';

void main() => runApp(MaterialApp(
    title: 'Nebula studio · Cosmos FX',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xffab91d8), brightness: Brightness.dark),
      fontFamily: 'Observatory',
      visualDensity: VisualDensity.compact,
      useMaterial3: true,
    ),
    home: const NebulaViewer()));

class NebulaViewer extends StatefulWidget {
  const NebulaViewer({super.key});
  @override
  State<NebulaViewer> createState() => _NebulaViewerState();
}

class _NebulaViewerState extends State<NebulaViewer> {
  final manager = NebulaSceneManager();
  var theme = NebulaTheme.orion;
  bool paused = false;
  static const presets = {42: 'assets/presets/v2/42'};

  @override
  void dispose() {
    manager.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        body: Stack(fit: StackFit.expand, children: [
          NebulaScene(
              manager: manager,
              theme: theme,
              paused: paused,
              bakedSeeds: presets),
          SafeArea(
              child: Padding(
            padding: const EdgeInsets.all(12),
            child: Align(
                alignment: Alignment.topRight,
                child: ListenableBuilder(
                  listenable: manager,
                  builder: (_, __) => SceneInspector(
                    title: identical(theme, NebulaTheme.orion) &&
                            listEquals(manager.layers, NebulaSceneManager.orion)
                        ? 'Orion Nebula'
                        : 'Custom nebula',
                    manager: manager,
                    theme: theme,
                    sceneControls: SceneControls(
                      theme: theme,
                      onChanged: (value) => setState(() => theme = value),
                      onReset: () {
                        manager.restoreOrion();
                        setState(() => theme = NebulaTheme.orion);
                      },
                      playback: PlaybackControls(
                        seed: theme.seed,
                        speed: theme.speed,
                        paused: paused,
                        baked: presets.containsKey(theme.seed) &&
                            theme.recipe == NebulaRecipe.orion,
                        onSeed: (seed) =>
                            setState(() => theme = theme.copyWith(seed: seed)),
                        onSpeed: (speed) => setState(
                            () => theme = theme.copyWith(speed: speed)),
                        onPause: () => setState(() => paused = !paused),
                      ),
                    ),
                  ),
                )),
          )),
        ]),
      );
}
