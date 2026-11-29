import 'package:cosmos_fx/scenes.dart';
import 'package:flutter/material.dart';
import 'add_layer.dart';
import 'layer_row.dart';

class StackEditor extends StatefulWidget {
  const StackEditor({super.key, required this.manager, required this.theme});
  final NebulaSceneManager manager;
  final NebulaTheme theme;
  @override
  State<StackEditor> createState() => _StackEditorState();
}

class _StackEditorState extends State<StackEditor> {
  bool adding = false;
  String? expanded;
  final scroll = ScrollController();
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final manager = widget.manager;
    final layers = manager.layers.reversed.toList();
    if (adding)
      return AddLayer(
          onCancel: () => setState(() => adding = false),
          onAdd: (asset) {
            final layer = manager.add(asset.kind, baseAsset: asset);
            setState(() {
              adding = false;
              expanded = layer.id;
            });
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (scroll.hasClients) scroll.jumpTo(0);
            });
          });
    return Column(children: [
      Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(children: [
            Expanded(child: Text('${layers.length} layers')),
            TextButton.icon(
                onPressed: () => setState(() => adding = true),
                icon: const Icon(Icons.add, size: 17),
                label: const Text('Add layer')),
          ])),
      Expanded(
          child: ReorderableListView.builder(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
              scrollController: scroll,
              buildDefaultDragHandles: false,
              itemCount: layers.length,
              // ignore: deprecated_member_use // Flutter 3.27 uses insertion indices.
              onReorder: (from, insertion) {
                final to = insertion > from ? insertion - 1 : insertion;
                manager.move(layers[from].id, layers.length - 1 - to);
              },
              itemBuilder: (_, index) {
                final layer = layers[index];
                return LayerRow(
                  key: ValueKey(layer.id),
                  layer: layer,
                  theme: widget.theme,
                  index: index,
                  expanded: expanded == layer.id,
                  onToggle: () => setState(
                      () => expanded = expanded == layer.id ? null : layer.id),
                  onUpdate: manager.update,
                  onDuplicate: () {
                    final copy = manager.duplicate(layer.id);
                    setState(() => expanded = copy.id);
                  },
                  onRemove: () {
                    manager.remove(layer.id);
                    setState(() => expanded = null);
                  },
                  onForward: index == 0
                      ? null
                      : () => manager.move(layer.id, layers.length - index),
                  onBackward: index == layers.length - 1
                      ? null
                      : () => manager.move(layer.id, layers.length - 2 - index),
                );
              })),
    ]);
  }
}
