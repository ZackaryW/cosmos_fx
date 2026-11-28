import 'package:cosmos_fx/src/scenes/nebula/artwork.dart';
import 'package:cosmos_fx/src/scenes/nebula/generator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/asset_binding.dart';

NebulaGenerator small(int seed, [NebulaRecipe recipe = NebulaRecipe.orion]) {
  final g = NebulaGenerator(seed, width: 96, height: 64, recipe: recipe);
  for (var y = 0; y < g.height; y++) {
    g.projectRow(y);
  }
  for (var y = 0; y < g.height; y++) {
    g.generateRow(y);
  }
  return g;
}

void main() {
  initializeAssetTests();
  test('every sprite is deterministic and changes with seed', () {
    final a = small(42), b = small(42), c = small(43);
    List<NebulaSpritePixels> sprites(NebulaGenerator g) =>
        [g.gas, g.rim, g.dust, g.starAtlas()];
    final xs = sprites(a), ys = sprites(b), zs = sprites(c);
    for (var i = 0; i < xs.length; i++) {
      expect(xs[i].rgba, orderedEquals(ys[i].rgba));
      expect(xs[i].rgba, isNot(orderedEquals(zs[i].rgba)));
    }
  });
  test('shape controls each change gas while preserving the seeded star sprite',
      () {
    final orion = small(42);
    for (final recipe in const [
      NebulaRecipe(spread: .8),
      NebulaRecipe(turbulence: .5),
      NebulaRecipe(filaments: 1.5),
      NebulaRecipe(edgeDetail: 0)
    ]) {
      final custom = small(42, recipe);
      expect(custom.gas.rgba, isNot(orderedEquals(orion.gas.rgba)));
      expect(custom.starAtlas().rgba, orderedEquals(orion.starAtlas().rgba));
    }
  });
  test('active seed leases share sprites and release them after the last use',
      () async {
    final first = NebulaArtwork.acquire(43), second = NebulaArtwork.acquire(43);
    expect(second, same(first));
    await first.ready;
    expect(first['stars'].width, 128);
    first.release();
    expect(second.loaded, isTrue);
    second.release();
    expect(second.loaded, isFalse);
  });
  test('offline preset and live upload produce equivalent sprite pixels',
      () async {
    final live = NebulaArtwork.acquire(42);
    final baked = NebulaArtwork.acquire(42,
        bundle: testBundle, directory: 'assets/presets/v2/42');
    try {
      await Future.wait([live.ready, baked.ready]);
      for (final pass in ['gas', 'rim', 'dust', 'stars']) {
        final a = (await live[pass].toByteData())!,
            b = (await baked[pass].toByteData())!;
        expect(a.lengthInBytes, b.lengthInBytes);
        var difference = 0;
        for (var i = 0; i < a.lengthInBytes; i++) {
          difference += (a.getUint8(i) - b.getUint8(i)).abs();
        }
        // Decoders and backends can round premultiplied channels differently.
        expect(difference / a.lengthInBytes, lessThan(.6), reason: pass);
      }
    } finally {
      live.release();
      baked.release();
    }
  });
  test('releasing a pending seed cancels preparation safely', () async {
    final art = NebulaArtwork.acquire(-1);
    final ready = art.ready;
    art.release();
    await ready;
    expect(art.loaded, isFalse);
  });
}
