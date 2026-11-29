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

  test('clear reuses both previously free and newly released slots', () {
    var created = 0;
    final pool = ParticlePool(2, () => [created++]);
    const short = Duration(milliseconds: 1);
    const long = Duration(seconds: 2);
    final original = <List<int>>{};
    pool.emit(short, original.add);
    pool.emit(long, original.add);
    pool.advance(short);
    pool.clear();
    pool.clear();
    expect(pool.active, isEmpty);
    expect(pool.allocatedCount, 2);
    expect(pool.capacity, 2);

    final reused = <List<int>>{};
    pool.emit(long, reused.add);
    pool.emit(short, reused.add);
    expect(reused, original);
    expect(created, 2);
    expect(pool.active.map((slot) => slot.age), [Duration.zero, Duration.zero]);
    expect(pool.active.map((slot) => slot.lifetime), [long, short]);
  });

  test('resize trims free slots, keeps newest survivors and grows lazily', () {
    var created = 0;
    final pool = ParticlePool(4, () => [created++]);
    const tick = Duration(milliseconds: 1);
    const long = Duration(seconds: 1);
    for (final life in [long, tick, long, long]) {
      pool.emit(life, (_) {});
    }
    pool.advance(tick);
    final survivors = pool.active.skip(1).toList();
    pool.resize(3);
    expect(pool.allocatedCount, 3);
    expect(pool.active.map((slot) => slot.value.single), [0, 2, 3]);
    pool.resize(2);
    pool.resize(2);
    expect(() => pool.resize(-1), throwsRangeError);
    expect(pool.capacity, 2);
    expect(pool.allocatedCount, 2);
    expect(pool.active, orderedEquals(survivors));
    expect(
        pool.active.every((s) => s.age == tick && s.lifetime == long), isTrue);
    pool.emit(long, (data) => data[0] = 4);
    expect(pool.active.map((s) => s.value.single), [3, 4]);

    pool.resize(0);
    pool.emit(long, (_) => fail('zero capacity'));
    expect(pool.activeCount, 0);
    expect(pool.allocatedCount, 0);
    pool.resize(8);
    expect(pool.allocatedCount, 0);
    expect(created, 4);
    pool.emit(long, (_) {});
    expect(created, 5);
    expect(pool.allocatedCount, 1);
  });

  test('caller-managed slots share eviction order and recycle selectively', () {
    var allocations = 0;
    final pool = ParticleSlotPool(3, () => [allocations++]);
    void emit(int value) => pool.emit((slot) => slot[0] = value);
    emit(1);
    emit(2);
    emit(3);
    final middle = pool.active.elementAt(1);
    pool.releaseWhere((slot) => slot.single.isEven);
    emit(4);
    expect(pool.active.map((slot) => slot.single), [1, 3, 4]);
    expect(pool.active.last, same(middle));
    emit(5);
    expect(pool.active.map((slot) => slot.single), [3, 4, 5]);
    pool.resize(1);
    expect(pool.active.single.single, 5);
    pool.clear();
    emit(6);
    expect(pool.allocatedCount, 1);
    expect(allocations, 3);
  });

  test('reset cannot shrink the pool while a slot is being emitted', () {
    var created = 0;
    final pool = ParticleSlotPool(1, () => [created++]);
    expect(() => pool.emit((_) => pool.resize(0)), throwsStateError);
    expect(pool.capacity, 1);
    expect(pool.activeCount, 0);
    expect(pool.allocatedCount, 1);

    pool.emit((slot) => slot[0] = 42);
    expect(created, 1);
    expect(pool.active.single, [42]);
    pool.resize(0);
    expect(pool.allocatedCount, 0);
  });

  test('factory and release callbacks cannot reenter the same pool', () {
    late ParticleSlotPool<int> pool;
    var first = true;
    pool = ParticleSlotPool(1, () {
      if (first) {
        first = false;
        pool.clear();
      }
      return 7;
    });
    expect(() => pool.emit((_) {}), throwsStateError);
    expect(pool.allocatedCount, 0);
    pool.emit((_) {});
    expect(
        () => pool.releaseWhere((_) {
              pool.emit((_) {});
              return true;
            }),
        throwsStateError);
    expect(pool.active.single, 7);
    pool.releaseWhere((_) {
      expect(() => pool.releaseWhere((_) => false), throwsStateError);
      return true;
    });
    expect(pool.activeCount, 0);
  });
}
