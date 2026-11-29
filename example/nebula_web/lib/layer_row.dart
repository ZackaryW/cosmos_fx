import 'package:cosmos_fx/scenes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'asset_preview.dart';
import 'inspector_slider.dart';
import 'layer_motion_controls.dart';

class LayerRow extends StatelessWidget {
  const LayerRow(
      {super.key,
      required this.layer,
      required this.theme,
      required this.index,
      required this.expanded,
      required this.onToggle,
      required this.onDuplicate,
      required this.onRemove,
      required this.onUpdate,
      this.onForward,
      this.onBackward});
  final NebulaLayer layer;
  final NebulaTheme theme;
  final int index;
  final bool expanded;
  final VoidCallback onToggle, onDuplicate, onRemove;
  final VoidCallback? onForward, onBackward;
  final ValueChanged<NebulaLayer> onUpdate;

  @override
  Widget build(BuildContext context) {
    final palette = theme.palette;
    final inheritedTint = switch (layer.kind) {
      NebulaLayerKind.outer => palette.gradient.outer,
      NebulaLayerKind.body => palette.gradient.body,
      NebulaLayerKind.core => palette.gradient.core,
      NebulaLayerKind.rim => palette.rim,
      NebulaLayerKind.dust => palette.dust,
      NebulaLayerKind.stars => palette.stars,
    };
    final detail = layer.crispness ??
        (switch (layer.kind) {
          NebulaLayerKind.rim => theme.rimCrispness,
          NebulaLayerKind.dust => theme.dustCrispness,
          _ => theme.gasCrispness,
        });
    final tint = layer.tint ?? inheritedTint;
    return Card(
        margin: const EdgeInsets.only(bottom: 4),
        elevation: 0,
        color: expanded ? const Color(0xff36303e) : const Color(0xff26222c),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        child: Column(children: [
          Row(children: [
            IconButton(
                tooltip: layer.visible ? 'Hide layer' : 'Show layer',
                icon: Icon(
                    layer.visible
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 18),
                onPressed: () =>
                    onUpdate(layer.copyWith(visible: !layer.visible))),
            Expanded(
                child: InkWell(
                    onTap: onToggle,
                    child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        child: Opacity(
                            opacity: layer.visible ? 1 : .55,
                            child: Row(children: [
                              AssetPreview(layer.baseAsset),
                              const SizedBox(width: 10),
                              Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                    Text(layer.baseAsset.label,
                                        overflow: TextOverflow.ellipsis),
                                    Text(
                                        layer.id == layer.kind.name
                                            ? layer.kind.label
                                            : '${layer.kind.label} · ${layer.id}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall),
                                  ])),
                              Icon(
                                  expanded
                                      ? Icons.expand_less
                                      : Icons.expand_more,
                                  size: 17),
                            ]))))),
            ReorderableDragStartListener(
                index: index,
                child: const Tooltip(
                    message: 'Drag to reorder',
                    child: Padding(
                        padding: EdgeInsets.all(8),
                        child: Icon(Icons.drag_indicator, size: 18)))),
          ]),
          if (expanded)
            Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Divider(),
                      DropdownButtonFormField<NebulaBaseAsset>(
                          key: ValueKey(layer.baseAsset),
                          // ignore: deprecated_member_use // Flutter 3.27.
                          value: layer.baseAsset,
                          isExpanded: true,
                          decoration: const InputDecoration(
                              labelText: 'Base asset', isDense: true),
                          items: [
                            for (final asset in layer.kind.bases)
                              DropdownMenuItem(
                                  value: asset, child: Text(asset.label))
                          ],
                          onChanged: (asset) {
                            if (asset != null)
                              onUpdate(layer.copyWith(baseAsset: asset));
                          }),
                      InspectorSlider(
                          label: 'Opacity',
                          value: layer.opacity,
                          min: 0,
                          max: 1,
                          onChanged: (v) =>
                              onUpdate(layer.copyWith(opacity: v))),
                      if (layer.kind != NebulaLayerKind.stars)
                        InspectorSlider(
                            label: 'Crispness',
                            value: detail,
                            min: 0,
                            max: 1,
                            onChanged: (v) =>
                                onUpdate(layer.copyWith(crispness: v))),
                      Row(children: [
                        CircleAvatar(radius: 9, backgroundColor: tint),
                        const SizedBox(width: 10),
                        Expanded(
                            child: TextFormField(
                                key: ValueKey(layer.tint == null
                                    ? inheritedTint
                                    : layer.id),
                                initialValue: tint
                                    // ignore: deprecated_member_use // Flutter 3.27.
                                    .value
                                    .toRadixString(16)
                                    .substring(2)
                                    .toUpperCase(),
                                decoration: InputDecoration(
                                    labelText: layer.tint == null
                                        ? 'Tint · scene color'
                                        : 'Tint',
                                    prefixText: '#',
                                    isDense: true),
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(
                                      RegExp('[a-fA-F0-9]')),
                                  LengthLimitingTextInputFormatter(6)
                                ],
                                onChanged: (v) {
                                  if (v.length == 6)
                                    onUpdate(layer.copyWith(
                                        tint: Color(0xff000000 |
                                            int.parse(v, radix: 16))));
                                })),
                      ]),
                      if (layer.tint != null || layer.crispness != null)
                        TextButton(
                            onPressed: () => onUpdate(layer.copyWith(
                                inheritTint: true, inheritCrispness: true)),
                            child: const Text('Use scene color and crispness')),
                      LayerMotionControls(layer: layer, onUpdate: onUpdate),
                      ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          title: const Text('Placement'),
                          children: [
                            InspectorSlider(
                                label: 'Scale',
                                value: layer.scale,
                                min: .25,
                                max: 2,
                                onChanged: (v) =>
                                    onUpdate(layer.copyWith(scale: v))),
                            InspectorSlider(
                                label: 'Horizontal',
                                value: layer.offset.dx,
                                min: -1,
                                max: 1,
                                onChanged: (v) => onUpdate(layer.copyWith(
                                    offset: Offset(v, layer.offset.dy)))),
                            InspectorSlider(
                                label: 'Vertical',
                                value: layer.offset.dy,
                                min: -1,
                                max: 1,
                                onChanged: (v) => onUpdate(layer.copyWith(
                                    offset: Offset(layer.offset.dx, v)))),
                          ]),
                      Wrap(alignment: WrapAlignment.spaceBetween, children: [
                        TextButton(
                            onPressed: onDuplicate,
                            child: const Text('Duplicate')),
                        TextButton(
                            onPressed: onRemove, child: const Text('Remove')),
                        IconButton(
                            tooltip: 'Move forward',
                            onPressed: onForward,
                            icon: const Icon(Icons.arrow_upward, size: 18)),
                        IconButton(
                            tooltip: 'Move backward',
                            onPressed: onBackward,
                            icon: const Icon(Icons.arrow_downward, size: 18)),
                      ]),
                    ])),
        ]));
  }
}
