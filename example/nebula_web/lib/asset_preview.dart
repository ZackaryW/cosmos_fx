import 'package:cosmos_fx/scenes.dart';
import 'package:flutter/material.dart';

extension LayerLabel on NebulaLayerKind {
  String get label => name[0].toUpperCase() + name.substring(1);
}

class AssetPreview extends StatelessWidget {
  const AssetPreview(this.asset,
      {super.key, this.width = 48, this.height = 32});
  final NebulaBaseAsset asset;
  final double width, height;
  @override
  Widget build(BuildContext context) => ClipRRect(
      borderRadius: BorderRadius.circular(5),
      child: Image.asset('assets/previews/${asset.name}.webp',
          width: width,
          height: height,
          fit: BoxFit.cover,
          excludeFromSemantics: true));
}
