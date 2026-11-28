import 'dart:ui';
import 'package:cosmos_fx/src/scenes/nebula/artwork.dart';
import 'package:cosmos_fx/src/scenes/nebula/layers.dart';
import 'package:cosmos_fx/scenes.dart' show NebulaScene, NebulaTheme;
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
    final a = NebulaComposition(art, 42, .64, const NebulaPalette());
    final b = NebulaComposition(art, 42, .64, const NebulaPalette());
    Future<Uint8List> pixels(NebulaComposition model, Size size,
        [CloudLayer? layer]) async {
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder);
      if (layer == null) {
        model.scene.paint(canvas, size);
      } else {
        canvas.drawColor(
            layer == model.rim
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
      const rim = Color(0xff7acafe);
      a.setCrispness(rim, gas: 0, dust: 0, rim: 0);
      final soft = await pixels(a, size);
      a.setCrispness(rim, gas: 1, dust: 1, rim: 1);
      final sharp = await pixels(a, size);
      expect(soft, isNot(orderedEquals(initial)));
      expect(sharp, isNot(orderedEquals(soft)));
      expect(sharp, isNot(orderedEquals(initial)));
      expect(a.scene.position, Duration.zero);
      a.setCrispness(rim, gas: .5, dust: .5, rim: .5);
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

      final layers = [a.gas, a.dust, a.rim];
      for (final layer in layers) {
        final neutral = await pixels(a, detailSize, layer);
        final others = layers.where((other) => other != layer).toList();
        final before = [
          for (final other in others) await pixels(a, detailSize, other)
        ];
        void adjust(double value) => a.setCrispness(rim,
            gas: layer == a.gas ? value : .5,
            dust: layer == a.dust ? value : .5,
            rim: layer == a.rim ? value : .5);
        adjust(0);
        final soft = await pixels(a, detailSize, layer);
        adjust(1);
        final sharp = await pixels(a, detailSize, layer);
        expect(soft, isNot(orderedEquals(sharp)));
        if (layer != a.rim) {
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
      a.gas.setGradient(const NebulaGradient(body: Color(0xff00ff00)),
          const Color(0xffffffff));
      expect(await pixels(a, size), isNot(orderedEquals(moving)));
      a.stars.density = .1;
      expect(await pixels(b, size), initial);
      await pixels(b, const Size(180, 320));
      expect(await pixels(b, size), initial);
      expect(a.stars.stars[0].x, b.stars.stars[0].x);
    } finally {
      a.dispose();
      b.dispose();
      art.release();
    }
  });
}
