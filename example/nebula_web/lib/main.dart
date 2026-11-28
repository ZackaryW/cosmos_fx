import 'package:cosmos_fx/scenes.dart';
import 'package:flutter/material.dart';
import 'gradient_editor.dart';

void main() => runApp(MaterialApp(
    title: 'Procedural Nebula · Cosmos FX',
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(useMaterial3: true).copyWith(
        textTheme: ThemeData.dark().textTheme.apply(fontFamily: 'Observatory')),
    home: const NebulaViewer()));

class NebulaViewer extends StatefulWidget {
  const NebulaViewer({super.key});
  @override
  State<NebulaViewer> createState() => _NebulaViewerState();
}

class _NebulaViewerState extends State<NebulaViewer> {
  int seed = NebulaTheme.orion.seed, rate = 1;
  bool editing = false;
  var theme = NebulaTheme.orion;
  static const presets = {42: "assets/presets/v2/42"};
  bool paused = false;
  static const rates = [.5, 1.0, 2.0];
  static const labels = ['0.5×', '1×', '2×'];
  static const lavender = Color(0xffdbcaf7);
  static const labelStyle = TextStyle(
      fontFamily: 'Observatory',
      fontSize: 11,
      letterSpacing: 1.4,
      color: Color(0xffc6bdd2));

  Widget controls() => Material(
      color: const Color(0xed191720),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0x387d778a))),
      child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(
                tooltip: 'Previous seed',
                onPressed: () => setState(() => seed--),
                icon: const Icon(Icons.chevron_left, size: 19)),
            Column(mainAxisSize: MainAxisSize.min, children: [
              Text(
                  (presets.containsKey(seed) &&
                          theme.recipe == NebulaRecipe.orion)
                      ? 'BAKED SEED'
                      : 'LIVE SEED',
                  style: labelStyle),
              Text('$seed',
                  style: const TextStyle(
                      fontSize: 17,
                      fontFeatures: [FontFeature.tabularFigures()]))
            ]),
            IconButton(
                tooltip: 'Next seed',
                onPressed: () => setState(() => seed++),
                icon: const Icon(Icons.chevron_right, size: 19)),
            const SizedBox(
                height: 30,
                child: VerticalDivider(width: 12, color: Color(0xff45404e))),
            TextButton(
                onPressed: () =>
                    setState(() => rate = (rate + 1) % rates.length),
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('SPEED', style: labelStyle),
                  Text(labels[rate], style: const TextStyle(fontSize: 17))
                ])),
            const SizedBox(width: 4),
            IconButton.filled(
                tooltip: paused ? 'Resume animation' : 'Pause animation',
                style: IconButton.styleFrom(
                    backgroundColor: lavender,
                    foregroundColor: const Color(0xff21172b)),
                onPressed: () => setState(() => paused = !paused),
                icon: Icon(
                    paused ? Icons.play_arrow_rounded : Icons.pause_rounded)),
          ])));
  @override
  Widget build(BuildContext context) =>
      Scaffold(body: LayoutBuilder(builder: (context, box) {
        final compact = box.maxWidth < 640;
        final inset = compact ? 20.0 : 40.0;
        final isOrion = identical(theme, NebulaTheme.orion) &&
            seed == NebulaTheme.orion.seed;
        final title = Text(isOrion ? 'Orion Nebula' : 'Custom nebula',
            style: TextStyle(
                fontFamily: 'Observatory',
                fontSize: compact ? 38 : 54,
                height: 1.1,
                letterSpacing: -2,
                fontWeight: FontWeight.w400,
                color: Colors.white));
        return Stack(fit: StackFit.expand, children: [
          NebulaScene(
              theme: theme,
              seed: seed,
              speed: rates[rate],
              paused: paused,
              bakedSeeds: presets),
          const IgnorePointer(
              child: DecoratedBox(
                  decoration: BoxDecoration(
                      gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                Color(0x55040810),
                Color(0x00040810),
                Color(0x00040810),
                Color(0xd2080812)
              ],
                          stops: [
                0,
                .15,
                .68,
                1
              ])))),
          SafeArea(
              child: Padding(
                  padding: EdgeInsets.all(inset),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.blur_on, color: lavender, size: 25),
                          SizedBox(width: 9),
                          Text('COSMOS FX',
                              style: TextStyle(
                                  fontFamily: 'Observatory',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: 2.8))
                        ]),
                        const Spacer(),
                        if (compact) ...[
                          title,
                          const SizedBox(height: 18),
                          FittedBox(fit: BoxFit.scaleDown, child: controls())
                        ] else
                          Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [title, controls()]),
                      ]))),
          Positioned(
              top: inset,
              right: inset,
              child: FilledButton.tonalIcon(
                  onPressed: () => setState(() => editing = !editing),
                  icon: const Icon(Icons.gradient, size: 18),
                  label: const Text('Customize'))),
          if (editing)
            Positioned(
                top: inset + 50,
                right: inset,
                width: (box.maxWidth - 2 * inset).clamp(1, 340).toDouble(),
                child: ConstrainedBox(
                    constraints: BoxConstraints(
                        maxHeight: (box.maxHeight - inset * 2 - 64)
                            .clamp(40, 500)
                            .toDouble()),
                    child: NebulaEditor(
                        theme: theme,
                        onClose: () => setState(() => editing = false),
                        onChanged: (t) => setState(() => theme = t),
                        onReset: () => setState(() {
                              theme = NebulaTheme.orion;
                              seed = theme.seed;
                              rate = 1;
                            })))),
        ]);
      }));
}
