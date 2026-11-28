import 'package:cosmos_fx/engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('bounded order and expired payload reuse', () {
    final p = ParticlePool(2, () => [0]);
    const long = Duration(seconds: 3), short = Duration(seconds: 1);
    void emit(int id, Duration life) => p.emit(life, (v) => v[0] = id);
    emit(1, long);
    emit(2, short);
    emit(3, long);
    expect(p.active.map((e) => e.value[0]), [2, 3]);
    final old = p.active.first.value;
    p.advance(short);
    emit(4, long);
    expect(p.active.map((e) => e.value[0]), [3, 4]);
    expect(p.allocatedCount, 2);
    expect(p.active.last.value, same(old));
    expect(p.active.last.age, Duration.zero);
    expect(p.active.last.lifetime, long);
    final zero = ParticlePool(0, () => throw StateError('unused'));
    zero.emit(long, (_) {
      fail('unused');
    });
    expect(zero.allocatedCount, 0);
  });
}
