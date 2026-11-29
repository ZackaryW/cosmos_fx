import 'dart:math' as math;
import 'package:cosmos_fx/scenes.dart';
import 'package:cosmos_fx/src/scenes/nebula/motion.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('rate and loop edits preserve phase and loop velocity', () {
    const period = 60.0, h = .0001;
    for (final base in [.11, .17, .62]) {
      final wave = MotionOscillator(base);
      final held = wave.angle(1234);
      wave.configure(1234, base * 1.65, period);
      expect(wave.angle(1234), held);
      double pose(double t) => math.sin(2 * wave.angle(t) + .73);
      expect(pose(1234 + period), closeTo(pose(1234), 1e-11));
      final before = (pose(1234 + period) - pose(1234 + period - h)) / h;
      final after = (pose(1234 + h) - pose(1234)) / h;
      expect(before, closeTo(after, .0005));
      wave.configure(1240, 0, period);
      expect(wave.angle(5000), wave.angle(1240));
    }
  });

  test('new and duplicated layers keep independent motion settings', () {
    final manager = NebulaSceneManager();
    final dust = manager.add(NebulaLayerKind.dust);
    expect(dust.localDrift, greaterThan(0));
    manager.update(
        dust.copyWith(followSceneFlow: false, localDrift: .7, localSpeed: .4));
    final copy = manager.duplicate(dust.id);
    expect([copy.followSceneFlow, copy.localDrift, copy.localSpeed],
        [false, .7, .4]);
    manager.update(copy.copyWith(localDrift: 0));
    expect(manager.layers.singleWhere((l) => l.id == dust.id).localDrift, .7);
    manager.dispose();
  });
}
