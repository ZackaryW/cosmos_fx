import 'package:cosmos_fx/scenes.dart';
import 'package:flutter/material.dart';
import 'inspector_slider.dart';

class SceneMotionControls extends StatelessWidget {
  const SceneMotionControls(
      {super.key, required this.theme, required this.onChanged});
  final NebulaTheme theme;
  final ValueChanged<NebulaTheme> onChanged;

  @override
  Widget build(BuildContext context) => Column(children: [
        InspectorSlider(
            label: 'Drift amount',
            value: theme.motion,
            min: 0,
            max: 2,
            onChanged: (v) => onChanged(theme.copyWith(motion: v))),
        InspectorSlider(
            label: 'Drift speed',
            value: theme.driftSpeed,
            min: 0,
            max: 2,
            onChanged: (v) => onChanged(theme.copyWith(driftSpeed: v))),
        InputDecorator(
            decoration: const InputDecoration(labelText: 'Loop duration'),
            child: DropdownButtonHideUnderline(
                child: DropdownButton<double>(
                    value: theme.loopSeconds,
                    isExpanded: true,
                    isDense: true,
                    items: [
                      for (final seconds in <double>{
                        0,
                        30,
                        60,
                        120,
                        240,
                        theme.loopSeconds
                      })
                        DropdownMenuItem(
                            value: seconds,
                            child: Text(seconds == 0
                                ? 'Continuous'
                                : '${seconds.toStringAsFixed(0)} seconds'))
                    ],
                    onChanged: (v) {
                      if (v != null) onChanged(theme.copyWith(loopSeconds: v));
                    }))),
        const SizedBox(height: 8),
        InputDecorator(
            decoration:
                const InputDecoration(labelText: 'When returning to the tab'),
            child: DropdownButtonHideUnderline(
                child: DropdownButton<FxTabReturn>(
                    value: theme.tabReturn,
                    isExpanded: true,
                    isDense: true,
                    items: const [
                      DropdownMenuItem(
                          value: FxTabReturn.resume,
                          child: Text('Resume from last frame')),
                      DropdownMenuItem(
                          value: FxTabReturn.catchUp,
                          child: Text('Catch up to elapsed time')),
                    ],
                    onChanged: (v) {
                      if (v != null) onChanged(theme.copyWith(tabReturn: v));
                    }))),
      ]);
}
