import 'package:cosmos_fx/scenes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class NebulaEditor extends StatefulWidget {
  const NebulaEditor(
      {super.key,
      required this.theme,
      required this.onChanged,
      required this.onReset,
      required this.onClose});
  final NebulaTheme theme;
  final ValueChanged<NebulaTheme> onChanged;
  final VoidCallback onReset, onClose;
  @override
  State<NebulaEditor> createState() => _NebulaEditorState();
}

class _NebulaEditorState extends State<NebulaEditor> {
  int tab = 0, selected = 1;
  late HSVColor hsv;
  final hex = TextEditingController();
  NebulaTheme get theme => widget.theme;
  List<Color> get colors {
    final p = theme.palette, g = p.gradient;
    return [g.outer, g.body, g.core, p.rim, p.dust, p.stars];
  }

  String format(Color c) =>
      c.toARGB32().toRadixString(16).substring(2).toUpperCase();
  @override
  void initState() {
    super.initState();
    _select(1);
  }

  @override
  void didUpdateWidget(NebulaEditor old) {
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
      _Control(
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
  Widget build(BuildContext context) => Material(
      color: const Color(0xf51b1822),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xff514858))),
      child: SingleChildScrollView(
          child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Expanded(
                          child: Text('Nebula theme',
                              style: TextStyle(fontSize: 17))),
                      IconButton(
                          tooltip: 'Restore Orion defaults',
                          icon: const Icon(Icons.restore, size: 19),
                          onPressed: widget.onReset),
                      IconButton(
                          tooltip: 'Close editor',
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: widget.onClose)
                    ]),
                    SegmentedButton<int>(
                        showSelectedIcon: false,
                        style: SegmentedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 1),
                            textStyle: const TextStyle(fontSize: 13)),
                        expandedInsets: EdgeInsets.zero,
                        segments: const [
                          ButtonSegment(value: 0, label: Text('Color')),
                          ButtonSegment(value: 1, label: Text('Shape')),
                          ButtonSegment(value: 2, label: Text('Layers')),
                          ButtonSegment(value: 3, label: Text('Crispness'))
                        ],
                        selected: {tab},
                        onSelectionChanged: (s) =>
                            setState(() => tab = s.first)),
                    const SizedBox(height: 14),
                    if (tab == 0) ...colorPanel(),
                    if (tab == 1) ...[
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
                    ],
                    if (tab == 3) ...[
                      control(
                          'Gas folds',
                          theme.gasCrispness,
                          0,
                          1,
                          (v) => widget
                              .onChanged(theme.copyWith(gasCrispness: v))),
                      control(
                          'Dust lanes',
                          theme.dustCrispness,
                          0,
                          1,
                          (v) => widget
                              .onChanged(theme.copyWith(dustCrispness: v))),
                      control(
                          'Rim',
                          theme.rimCrispness,
                          0,
                          1,
                          (v) => widget
                              .onChanged(theme.copyWith(rimCrispness: v))),
                      const Text('Orion uses 0.50 for each layer.'),
                    ],
                    if (tab == 2) ...[
                      control('Exposure', theme.exposure, 0, 2.5,
                          (v) => widget.onChanged(theme.copyWith(exposure: v))),
                      control(
                          'Rim',
                          theme.rimStrength,
                          0,
                          1,
                          (v) =>
                              widget.onChanged(theme.copyWith(rimStrength: v))),
                      control(
                          'Dust',
                          theme.dustStrength,
                          0,
                          1,
                          (v) => widget
                              .onChanged(theme.copyWith(dustStrength: v))),
                      control('Stars', theme.density, 0, 1,
                          (v) => widget.onChanged(theme.copyWith(density: v))),
                      control('Drift', theme.motion, 0, 2,
                          (v) => widget.onChanged(theme.copyWith(motion: v)))
                    ],
                  ]))));
}

class _Control extends StatefulWidget {
  const _Control(
      {super.key,
      required this.label,
      required this.value,
      required this.min,
      required this.max,
      required this.onChanged,
      required this.onRelease});
  final String label;
  final double value, min, max;
  final ValueChanged<double> onChanged;
  final bool onRelease;
  @override
  State<_Control> createState() => _ControlState();
}

class _ControlState extends State<_Control> {
  double? draft;
  @override
  Widget build(BuildContext context) {
    final v = draft ?? widget.value;
    return Row(children: [
      SizedBox(width: 76, child: Text(widget.label)),
      Expanded(
          child: Slider(
              value: v,
              min: widget.min,
              max: widget.max,
              semanticFormatterCallback: (value) =>
                  '${widget.label} ${value.toStringAsFixed(2)}',
              onChanged: (value) {
                if (widget.onRelease) {
                  setState(() => draft = value);
                } else {
                  widget.onChanged(value);
                }
              },
              onChangeEnd: (value) {
                if (widget.onRelease) {
                  setState(() => draft = null);
                  widget.onChanged(value);
                }
              })),
      SizedBox(
          width: 34,
          child: Text(v.toStringAsFixed(widget.max > 10 ? 0 : 2),
              textAlign: TextAlign.end))
    ]);
  }
}
