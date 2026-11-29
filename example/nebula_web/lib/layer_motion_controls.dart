import 'package:cosmos_fx/scenes.dart';
import 'package:flutter/material.dart';
import 'inspector_slider.dart';

class LayerMotionControls extends StatelessWidget {
  const LayerMotionControls(
      {super.key, required this.layer, required this.onUpdate});
  final NebulaLayer layer;
  final ValueChanged<NebulaLayer> onUpdate;

  @override
  Widget build(BuildContext context) {
    final stars = layer.kind == NebulaLayerKind.stars;
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(stars ? 'Twinkle' : 'Motion'),
      children: stars
          ? [
              InspectorSlider(
                  label: 'Strength',
                  value: layer.twinkleStrength,
                  min: 0,
                  max: 1,
                  onChanged: (v) =>
                      onUpdate(layer.copyWith(twinkleStrength: v))),
              InspectorSlider(
                  label: 'Rate',
                  value: layer.twinkleRate,
                  min: 0,
                  max: 2,
                  onChanged: (v) => onUpdate(layer.copyWith(twinkleRate: v))),
            ]
          : [
              SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Follow scene flow'),
                  value: layer.followSceneFlow,
                  onChanged: (v) =>
                      onUpdate(layer.copyWith(followSceneFlow: v))),
              InspectorSlider(
                  label: 'Local drift',
                  value: layer.localDrift,
                  min: 0,
                  max: 1,
                  onChanged: (v) => onUpdate(layer.copyWith(localDrift: v))),
              InspectorSlider(
                  label: 'Local speed',
                  value: layer.localSpeed,
                  min: 0,
                  max: 2,
                  onChanged: (v) => onUpdate(layer.copyWith(localSpeed: v))),
            ],
    );
  }
}
