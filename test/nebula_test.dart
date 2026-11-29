import 'dart:ui';
import 'package:cosmos_fx/engine.dart';
import 'package:cosmos_fx/src/scenes/nebula/artwork.dart';
import 'package:cosmos_fx/src/scenes/nebula/layers.dart';
import 'package:cosmos_fx/src/scenes/nebula/composition.dart';
import 'package:cosmos_fx/scenes.dart'
    show
        NebulaScene,
        NebulaTheme,
        NebulaSceneManager,
        NebulaLayer,
        NebulaBaseAsset,
        NebulaLayerKind;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show DefaultAssetBundle, SizedBox;
import 'package:flutter_test/flutter_test.dart';
import 'support/asset_binding.dart';

void main() {
  initializeAssetTests();
  test(
      'seeded layout has a stable prefix across instances and viewport changes',
      () {
    final a = NebulaStar.field(7, 100),
        b = NebulaStar.field(7, 200),
        c = NebulaStar.field(8, 100);
    for (var i = 0; i < a.length; i++) {
      expect([a[i].x, a[i].y, a[i].phase], [b[i].x, b[i].y, b[i].phase]);
    }
    expect(c[0].x, isNot(a[0].x));
  });
  testWidgets(
      'replacing sprites while the scene is ticking retires the old view safely',
      (tester) async {
    const fixture = 'assets/presets/v2/42';
    const presets = {42: fixture, 43: fixture};
    final leases = [
      for (final seed in presets.keys)
        NebulaArtwork.acquire(seed, bundle: testBundle, directory: fixture)
    ];
    try {
      await tester
          .runAsync(() => Future.wait(leases.map((lease) => lease.ready)));
      for (final seed in [42, 43, 42]) {
        await tester.pumpWidget(DefaultAssetBundle(
            bundle: testBundle,
            child: NebulaScene(seed: seed, bakedSeeds: presets)));
        await tester.pump(const Duration(milliseconds: 16));
        await tester.pump(const Duration(milliseconds: 16));
        expect(tester.takeException(), isNull);
      }
    } finally {
      await tester.pumpWidget(const SizedBox());
      for (final lease in leases) {
        lease.release();
      }
    }
  });
  test('editing one layer preserves the other two theme values', () {
    final gas = NebulaTheme.orion.copyWith(gasCrispness: .8);
    final dust = gas.copyWith(dustCrispness: .3);
    final rim = dust.copyWith(rimCrispness: .95);
    expect(
        [gas.gasCrispness, gas.dustCrispness, gas.rimCrispness], [.8, .5, .5]);
    expect(
        [rim.gasCrispness, rim.dustCrispness, rim.rimCrispness], [.8, .3, .95]);
    final shared = rim.copyWith(crispness: .6, dustCrispness: .2);
    expect([shared.gasCrispness, shared.dustCrispness, shared.rimCrispness],
        [.6, .2, .6]);
  });
  test('scene manager preserves IDs and properties through stack edits', () {
    expect(
        () => NebulaSceneManager(const [
              NebulaLayer('a', NebulaLayerKind.core),
              NebulaLayer('a', NebulaLayerKind.rim)
            ]),
        throwsArgumentError);
    final manager = NebulaSceneManager([]);
    var edits = 0;
    manager.addListener(() => edits++);
    for (final kind in NebulaLayerKind.values) {
      final base = manager.add(kind);
      final other = manager.duplicate(base.id);
      manager
          .update(other.copyWith(opacity: .4, offset: const Offset(.1, -.2)));
      manager.move(other.id, 0);
      expect(manager.layers.first.id, other.id);
      expect(manager.layers.first.opacity, .4);
      expect(manager.layers.first.offset, const Offset(.1, -.2));
      expect(manager.layers.singleWhere((l) => l.id == base.id).opacity, 1);
    }
    expect(manager.layers.length, 12);
    expect(edits, 24);
    for (final entry in manager.layers) {
      manager.remove(entry.id);
    }
    expect(manager.layers, isEmpty);
    manager.restoreOrion();
    expect(manager.layers, NebulaSceneManager.orion);
    manager.dispose();
  });

  test('asset choices are type-safe and survive duplication', () {
    final manager = NebulaSceneManager([]);
    final rim = manager.add(NebulaLayerKind.rim,
        baseAsset: NebulaBaseAsset.diffuseEdge);
    final copy = manager.duplicate(rim.id);
    expect(copy.baseAsset, rim.baseAsset);
    expect(
        () =>
            manager.update(copy.copyWith(baseAsset: NebulaBaseAsset.thinDust)),
        throwsArgumentError);
    expect(
        () => manager.add(NebulaLayerKind.body,
            baseAsset: NebulaBaseAsset.softCore),
        throwsArgumentError);
    expect(manager.layers.length, 2);
    manager.update(copy.copyWith(baseAsset: NebulaBaseAsset.broadEmission));
    expect(manager.layers.first.baseAsset, NebulaBaseAsset.diffuseEdge);
    manager.dispose();
  });

  test(
      'stack renders the original Orion frame and supports repeated passes at a held time',
      () async {
    const palette = NebulaPalette();
    final art = NebulaArtwork.acquire(42,
        bundle: testBundle, directory: 'assets/presets/v2/42');
    await art.ready;
    final model = NebulaComposition(art, 42);
    final manager = NebulaSceneManager();
    void refresh() =>
        model.configure(manager.layers, NebulaTheme.orion, palette, .64);
    manager.addListener(refresh);
    refresh();
    final phase = NebulaPhase();
    final gas = CloudLayer(phase, art['gas'], CloudPass.gas, palette.gas)
      ..setGradient(palette.gradient, palette.gas);
    final rim = CloudLayer(phase, art['rim'], CloudPass.rim, palette.rim)
      ..setRimProfile(palette.rim, .5, packed: true);
    final dust = CloudLayer(phase, art['dust'], CloudPass.dust, palette.dust);
    final original = FxScene([
      gas,
      rim,
      dust,
      StarLayer(phase, art['stars'], 42, .64, palette.stars)
    ]);
    Future<Uint8List> frame(FxScene scene) async {
      final recorder = PictureRecorder();
      scene.paint(Canvas(recorder), const Size(300, 200));
      final pic = recorder.endRecording(), image = await pic.toImage(300, 200);
      final bytes = (await image.toByteData())!.buffer.asUint8List();
      image.dispose();
      pic.dispose();
      return bytes;
    }

    try {
      const held = Duration(seconds: 3);
      model.scene.seek(held);
      original.seek(held);
      final orion = await frame(original);
      expect(await frame(model.scene), orion);
      for (final kind in NebulaLayerKind.values) {
        final copy = manager.duplicate(kind.name);
        manager
            .update(copy.copyWith(offset: const Offset(.18, .06), scale: .85));
        expect(await frame(model.scene), isNot(orderedEquals(orion)),
            reason: kind.name);
        manager.update(manager.layers
            .singleWhere((l) => l.id == copy.id)
            .copyWith(visible: false));
        expect(await frame(model.scene), orion);
        manager.remove(copy.id);
      }
      for (final layer in manager.layers) {
        for (final asset in layer.kind.bases.skip(1)) {
          manager.update(layer.copyWith(baseAsset: asset));
          expect(await frame(model.scene), isNot(orderedEquals(orion)),
              reason: asset.label);
        }
        manager.update(layer);
      }
      final loopTheme = NebulaTheme.orion.copyWith(loopSeconds: 60);
      final altered = [
        for (final l in manager.layers)
          l.kind == NebulaLayerKind.body
              ? l.copyWith(localDrift: .7, followSceneFlow: false)
              : l
      ];
      model.configure(altered, loopTheme, palette, .64);
      final start = await frame(model.scene);
      model.scene.seek(held + const Duration(seconds: 60));
      expect(await frame(model.scene), start);
      model.scene.seek(held + const Duration(seconds: 12));
      expect(await frame(model.scene), isNot(orderedEquals(start)));
      final star = manager.layers.last.copyWith(twinkleStrength: 0);
      model.configure([star], loopTheme, palette, .64);
      final steady = await frame(model.scene);
      model.scene.seek(held);
      expect(await frame(model.scene), steady);
      refresh();
      manager.move('dust', 0);
      expect(await frame(model.scene), isNot(orderedEquals(orion)));
      manager.restoreOrion();
      expect(model.scene.position, held);
      expect(await frame(model.scene), orion);
      for (final layer in manager.layers) {
        manager.remove(layer.id);
      }
      expect(model.scene.animating, isFalse);
      expect((await frame(model.scene)).every((b) => b == 0), isTrue);
    } finally {
      manager.dispose();
      model.dispose();
      original.dispose();
      gas.dispose();
      rim.dispose();
      dust.dispose();
      art.release();
    }
  });

  test('speed change anchors current visual phase', () {
    final phase = NebulaPhase()..setRate(0, 2);
    expect(phase.at(4), 8);
    phase.setRate(4, .5);
    expect(phase.at(4), 8);
    expect(phase.at(6), 9);
  });
  test('packaged scene layers render, move, resize and share only artwork',
      () async {
    final art = NebulaArtwork.acquire(42);
    await art.ready;
    final a = NebulaComposition(art, 42)
      ..configure(NebulaSceneManager.orion, NebulaTheme.orion,
          const NebulaPalette(), .64);
    final b = NebulaComposition(art, 42)
      ..configure(NebulaSceneManager.orion, NebulaTheme.orion,
          const NebulaPalette(), .64);
    Future<Uint8List> pixels(NebulaComposition model, Size size,
        [CloudLayer? layer]) async {
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder);
      if (layer == null) {
        model.scene.paint(canvas, size);
      } else {
        canvas.drawColor(
            layer == model.rendererFor('rim')
                ? const Color(0xff000000)
                : const Color(0xffffffff),
            BlendMode.src);
        layer.paint(canvas, size);
      }
      final pic = recorder.endRecording(),
          im = await pic.toImage(size.width.toInt(), size.height.toInt());
      final data = (await im.toByteData())!.buffer.asUint8List();
      im.dispose();
      pic.dispose();
      return data;
    }

    try {
      const size = Size(320, 200);
      final initial = await pixels(a, size);
      expect(initial.where((v) => v > 200).length, greaterThan(1000));
      void configure(
              {required double gas,
              required double dust,
              required double rim}) =>
          a.configure(
              NebulaSceneManager.orion,
              NebulaTheme.orion.copyWith(
                  gasCrispness: gas, dustCrispness: dust, rimCrispness: rim),
              const NebulaPalette(),
              .64);
      configure(gas: 0, dust: 0, rim: 0);
      final soft = await pixels(a, size);
      configure(gas: 1, dust: 1, rim: 1);
      final sharp = await pixels(a, size);
      expect(soft, isNot(orderedEquals(initial)));
      expect(sharp, isNot(orderedEquals(soft)));
      expect(sharp, isNot(orderedEquals(initial)));
      expect(a.scene.position, Duration.zero);
      configure(gas: .5, dust: .5, rim: .5);
      expect(await pixels(a, size), initial);
      // Measure each pass on its own so the cyan rim cannot account for
      // sharper interiors. Adjacent-pixel differences measure local contrast.
      const detailSize = Size(640, 420);
      int edgeEnergy(Uint8List rgba) {
        var sum = 0;
        final stride = detailSize.width.toInt() * 4;
        for (var y = 1; y < detailSize.height; y++) {
          for (var x = 1; x < detailSize.width; x++) {
            final i = y * stride + x * 4 + 1;
            sum += (rgba[i] - rgba[i - 4]).abs() +
                (rgba[i] - rgba[i - stride]).abs();
          }
        }
        return sum;
      }

      final layers = [
        (a.rendererFor('outer') as CloudLayer),
        (a.rendererFor('dust') as CloudLayer),
        (a.rendererFor('rim') as CloudLayer)
      ];
      for (final layer in layers) {
        final neutral = await pixels(a, detailSize, layer);
        final others = layers.where((other) => other != layer).toList();
        final before = [
          for (final other in others) await pixels(a, detailSize, other)
        ];
        void adjust(double value) => configure(
            gas: layer == (a.rendererFor('outer') as CloudLayer) ? value : .5,
            dust: layer == (a.rendererFor('dust') as CloudLayer) ? value : .5,
            rim: layer == (a.rendererFor('rim') as CloudLayer) ? value : .5);
        adjust(0);
        final soft = await pixels(a, detailSize, layer);
        adjust(1);
        final sharp = await pixels(a, detailSize, layer);
        expect(soft, isNot(orderedEquals(sharp)));
        if (layer != (a.rendererFor('rim') as CloudLayer)) {
          expect(edgeEnergy(sharp), greaterThan(edgeEnergy(neutral) * 1.1),
              reason: layer.pass.name);
          expect(edgeEnergy(soft), lessThan(edgeEnergy(neutral) * .95),
              reason: layer.pass.name);
        }
        for (var i = 0; i < others.length; i++) {
          expect(await pixels(a, detailSize, others[i]), before[i]);
        }
        adjust(.5);
        expect(await pixels(a, detailSize, layer), neutral);
      }
      a.scene.advance(const Duration(seconds: 3));
      final moving = await pixels(a, size);
      var changed = 0;
      for (var i = 0; i < initial.length; i += 4) {
        if ((initial[i] - moving[i]).abs() > 3) changed++;
      }
      expect(changed, greaterThan(2500));
      expect(await pixels(b, size), initial);
      (a.rendererFor('outer') as CloudLayer).setGradient(
          const NebulaGradient(body: Color(0xff00ff00)),
          const Color(0xffffffff));
      expect(await pixels(a, size), isNot(orderedEquals(moving)));
      (a.rendererFor('stars') as StarLayer).density = .1;
      expect(await pixels(b, size), initial);
      await pixels(b, const Size(180, 320));
      expect(await pixels(b, size), initial);
      expect((a.rendererFor('stars') as StarLayer).stars[0].x,
          (b.rendererFor('stars') as StarLayer).stars[0].x);
    } finally {
      a.dispose();
      b.dispose();
      art.release();
    }
  });
}
