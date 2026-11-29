enum NebulaLayerKind {
  outer,
  body,
  core,
  rim,
  dust,
  stars;

  bool get isGas => this == outer || this == body || this == core;
  Iterable<NebulaBaseAsset> get bases =>
      NebulaBaseAsset.values.where((asset) => asset.kind == this);
}

/// Named views of the current seed's emission channels, masks and star atlas.
enum NebulaBaseAsset {
  orionHalo(NebulaLayerKind.outer, 'Orion halo'),
  diffuseHalo(NebulaLayerKind.outer, 'Diffuse halo'),
  orionBody(NebulaLayerKind.body, 'Orion body'),
  foldedEmission(NebulaLayerKind.body, 'Folded emission'),
  orionCore(NebulaLayerKind.core, 'Orion core'),
  softCore(NebulaLayerKind.core, 'Soft core'),
  filamentFront(NebulaLayerKind.rim, 'Filament front'),
  broadEmission(NebulaLayerKind.rim, 'Broad emission'),
  diffuseEdge(NebulaLayerKind.rim, 'Diffuse edge'),
  orionDust(NebulaLayerKind.dust, 'Orion dust'),
  thinDust(NebulaLayerKind.dust, 'Thin dust'),
  sparseField(NebulaLayerKind.stars, 'Sparse field'),
  denseField(NebulaLayerKind.stars, 'Dense field');

  const NebulaBaseAsset(this.kind, this.label);
  final NebulaLayerKind kind;
  final String label;
}
