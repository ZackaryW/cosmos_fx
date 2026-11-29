import 'package:cosmos_fx/scenes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'inspector_slider.dart';
import 'scene_motion_controls.dart';

class SceneControls extends StatefulWidget {
  const SceneControls(
      {super.key,
      required this.theme,
      required this.onChanged,
      required this.onReset,
      required this.playback});
  final NebulaTheme theme;
  final ValueChanged<NebulaTheme> onChanged;
  final VoidCallback onReset;
  final Widget playback;
  @override
  State<SceneControls> createState() => _SceneControlsState();
}

class _SceneControlsState extends State<SceneControls> {
  int selected = 1;
  late HSVColor hsv;
  final hex = TextEditingController();
  NebulaTheme get theme => widget.theme;
  List<Color> get colors {
    final p = theme.palette, g = p.gradient;
    return [g.outer, g.body, g.core, p.rim, p.dust, p.stars];
  }

  String format(Color c) =>
      // ignore: deprecated_member_use // Flutter 3.27.
      c.value.toRadixString(16).substring(2).toUpperCase();
  @override
  void initState() {
    super.initState();
    _select(1);
  }

  @override
  void didUpdateWidget(SceneControls old) {
    super.didUpdateWidget(old);
    if (identical(theme, NebulaTheme.orion) && !identical(old.theme, theme))
      _select(selected);
  }

  void _select(int i) {
    selected = i;
    hsv = HSVColor.fromColor(colors[i]);
    hex.text = format(colors[i]);
  }

  void _edit(HSVColor c, {bool syncHex = true}) {
    final values = colors..[selected] = c.toColor();
    setState(() {
      hsv = c;
      if (syncHex) hex.text = format(values[selected]);
    });
    widget.onChanged(theme.copyWith(
        palette: NebulaPalette(
            gas: theme.palette.gas,
            gradient: NebulaGradient(
                outer: values[0], body: values[1], core: values[2]),
            rim: values[3],
            dust: values[4],
            stars: values[5])));
  }

  @override
  void dispose() {
    hex.dispose();
    super.dispose();
  }

  Widget control(String name, double value, double min, double max,
          ValueChanged<double> update, {bool onRelease = false}) =>
      InspectorSlider(
          key: ValueKey(name),
          label: name,
          value: value,
          min: min,
          max: max,
          onChanged: update,
          onRelease: onRelease);
  List<Widget> colorPanel() => [
        Container(
            height: 10,
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                gradient: LinearGradient(colors: colors.take(3).toList()))),
        const SizedBox(height: 10),
        Wrap(
            spacing: 5,
            runSpacing: 4,
            children: List.generate(
                6,
                (i) => ChoiceChip(
                    avatar: CircleAvatar(backgroundColor: colors[i], radius: 7),
                    showCheckmark: false,
                    selected: i == selected,
                    label: Text(
                        ['Outer', 'Body', 'Core', 'Rim', 'Dust', 'Stars'][i]),
                    onSelected: (_) => setState(() => _select(i))))),
        control('Hue', hsv.hue, 0, 360, (v) => _edit(hsv.withHue(v))),
        control('Saturation', hsv.saturation, 0, 1,
            (v) => _edit(hsv.withSaturation(v))),
        control('Brightness', hsv.value, 0, 1, (v) => _edit(hsv.withValue(v))),
        TextField(
            key: const PageStorageKey('hex-color-field'),
            controller: hex,
            decoration: const InputDecoration(
                labelText: 'Hex color',
                prefixText: '#',
                isDense: true,
                border: OutlineInputBorder()),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp('[a-fA-F0-9]')),
              LengthLimitingTextInputFormatter(6)
            ],
            onChanged: (s) {
              if (s.length == 6)
                _edit(
                    HSVColor.fromColor(
                        Color(0xff000000 | int.parse(s, radix: 16))),
                    syncHex: false);
            })
      ];
  void shape(
      {double? spread,
      double? turbulence,
      double? filaments,
      double? edgeDetail}) {
    final r = theme.recipe;
    widget.onChanged(theme.copyWith(
        recipe: NebulaRecipe(
            spread: spread ?? r.spread,
            turbulence: turbulence ?? r.turbulence,
            filaments: filaments ?? r.filaments,
            edgeDetail: edgeDetail ?? r.edgeDetail)));
  }

  @override
  Widget build(BuildContext context) => ListView(
          key: const PageStorageKey('scene-controls'),
          padding: const EdgeInsets.fromLTRB(14, 2, 14, 12),
          children: [
            widget.playback,
            section('Motion', [
              SceneMotionControls(theme: theme, onChanged: widget.onChanged)
            ]),
            section('Color', colorPanel()),
            section('Shape', [
              control('Spread', theme.recipe.spread, .65, 1.5,
                  (v) => shape(spread: v),
                  onRelease: true),
              control('Turbulence', theme.recipe.turbulence, 0, 2,
                  (v) => shape(turbulence: v),
                  onRelease: true),
              control('Filaments', theme.recipe.filaments, 0, 2,
                  (v) => shape(filaments: v),
                  onRelease: true),
              control('Edge detail', theme.recipe.edgeDetail, 0, 2,
                  (v) => shape(edgeDetail: v),
                  onRelease: true)
            ]),
            section('Crispness', [
              control('Gas folds', theme.gasCrispness, 0, 1,
                  (v) => widget.onChanged(theme.copyWith(gasCrispness: v))),
              control('Dust lanes', theme.dustCrispness, 0, 1,
                  (v) => widget.onChanged(theme.copyWith(dustCrispness: v))),
              control('Rim', theme.rimCrispness, 0, 1,
                  (v) => widget.onChanged(theme.copyWith(rimCrispness: v))),
            ]),
            section('Light and density', [
              control('Exposure', theme.exposure, 0, 2.5,
                  (v) => widget.onChanged(theme.copyWith(exposure: v))),
              control('Rim', theme.rimStrength, 0, 1,
                  (v) => widget.onChanged(theme.copyWith(rimStrength: v))),
              control('Dust', theme.dustStrength, 0, 1,
                  (v) => widget.onChanged(theme.copyWith(dustStrength: v))),
              control('Stars', theme.density, 0, 1,
                  (v) => widget.onChanged(theme.copyWith(density: v))),
            ]),
            OutlinedButton.icon(
                onPressed: widget.onReset,
                icon: const Icon(Icons.restore),
                label: const Text('Restore Orion defaults')),
          ]);

  Widget section(String title, List<Widget> children) => ExpansionTile(
        key: PageStorageKey('scene-$title'),
        tilePadding: EdgeInsets.zero,
        title: Text(title),
        childrenPadding: const EdgeInsets.only(bottom: 8),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      );
}
