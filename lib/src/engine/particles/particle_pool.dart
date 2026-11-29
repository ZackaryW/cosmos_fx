import 'particle_slot_pool.dart';

/// The pool owns the slot and its age. The emitter resets the payload on reuse.
abstract interface class ParticleSlot<T> {
  T get value;
  Duration get age;
  Duration get lifetime;
}

final class _TimedSlot<T> implements ParticleSlot<T> {
  _TimedSlot(this.value);
  @override
  final T value;
  @override
  Duration age = Duration.zero;
  @override
  Duration lifetime = Duration.zero;
}

/// A bounded pool with engine-managed age and finite lifetimes.
class ParticlePool<T> {
  ParticlePool(int capacity, this.create)
      : _slots = ParticleSlotPool(capacity, () => _TimedSlot(create()));

  final T Function() create;
  final ParticleSlotPool<_TimedSlot<T>> _slots;
  int get capacity => _slots.capacity;
  Iterable<ParticleSlot<T>> get active => _slots.active;
  int get activeCount => _slots.activeCount;
  int get allocatedCount => _slots.allocatedCount;

  /// Releases active slots and retains their payloads for reuse.
  void clear() => _slots.clear();
  /// Keeps the newest survivors when shrinking and allocates lazily on growth.
  void resize(int capacity) => _slots.resize(capacity);

  void emit(Duration lifetime, void Function(T value) reset) {
    if (lifetime <= Duration.zero) throw ArgumentError.value(lifetime);
    _slots.emit((slot) {
      reset(slot.value);
      slot.age = Duration.zero;
      slot.lifetime = lifetime;
    });
  }

  void advance(Duration delta) {
    if (delta.isNegative) throw ArgumentError.value(delta);
    _slots.releaseWhere((slot) {
      slot.age += delta;
      return slot.age >= slot.lifetime;
    });
  }
}
