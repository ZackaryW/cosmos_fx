import 'package:cosmos_fx/scenes.dart';
import 'package:flutter/material.dart';
import 'asset_preview.dart';

class AddLayer extends StatefulWidget {
  const AddLayer({super.key, required this.onAdd, required this.onCancel});
  final ValueChanged<NebulaBaseAsset> onAdd;
  final VoidCallback onCancel;
  @override
  State<AddLayer> createState() => _AddLayerState();
}

class _AddLayerState extends State<AddLayer> {
  NebulaLayerKind? kind;
  NebulaBaseAsset? selection;

  @override
  Widget build(BuildContext context) {
    final type = kind;
    return ListView(padding: const EdgeInsets.all(14), children: [
      Text(type == null ? 'Choose layer type' : 'Choose base asset',
          style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      if (type == null)
        for (final choice in NebulaLayerKind.values)
          ListTile(
              leading: AssetPreview(choice.bases.first),
              title: Text(choice.label),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => setState(() => kind = choice))
      else
        for (final asset in type.bases)
          ListTile(
              leading: AssetPreview(asset),
              title: Text(asset.label),
              selected: selection == asset,
              trailing: Icon(selection == asset
                  ? Icons.check_circle
                  : Icons.radio_button_unchecked),
              onTap: () => setState(() => selection = asset)),
      const SizedBox(height: 8),
      Row(children: [
        TextButton(
            onPressed: type == null
                ? widget.onCancel
                : () => setState(() {
                      kind = null;
                      selection = null;
                    }),
            child: Text(type == null ? 'Cancel' : 'Change type')),
        const Spacer(),
        if (type != null)
          FilledButton(
              onPressed:
                  selection == null ? null : () => widget.onAdd(selection!),
              child: Text('Add ${type.name} layer')),
      ]),
    ]);
  }
}
