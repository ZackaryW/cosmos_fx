import 'dart:collection';

/// The pool owns the slot and its age. The emitter resets the payload on reuse.
abstract interface class ParticleSlot<T> {
  T get value;
  Duration get age;
  Duration get lifetime;
}

final class _Slot<T> extends LinkedListEntry<_Slot<T>>
    implements ParticleSlot<T> {
  _Slot(this.value);
  @override
  final T value;
  @override
  Duration age = Duration.zero;
  @override
  Duration lifetime = Duration.zero;
}

class ParticlePool<T> {
  ParticlePool(this.capacity, this.create) {
    if (capacity < 0) throw RangeError.value(capacity);
  }
  final int capacity;
  final T Function() create;
  final _active = LinkedList<_Slot<T>>();
  final _free = <_Slot<T>>[];
  Iterable<ParticleSlot<T>> get active => _active.map((slot) => slot);
  int get activeCount => _active.length;
  int get allocatedCount => _active.length + _free.length;

  void emit(Duration lifetime, void Function(T value) reset) {
    if (lifetime <= Duration.zero) throw ArgumentError.value(lifetime);
    if (capacity == 0) return;
    late final _Slot<T> slot;
    if (_free.isNotEmpty) {
      slot = _free.removeLast();
    } else if (_active.length == capacity) {
      slot = _active.first..unlink();
    } else {
      slot = _Slot(create());
    }
    try {
      reset(slot.value);
    } catch (_) {
      _free.add(slot);
      rethrow;
    }
    slot.age = Duration.zero;
    slot.lifetime = lifetime;
    _active.add(slot);
  }

  void advance(Duration delta) {
    if (delta.isNegative) throw ArgumentError.value(delta);
    var slot = _active.firstOrNull;
    while (slot != null) {
      final next = slot.next;
      slot.age += delta;
      if (slot.age >= slot.lifetime) {
        slot.unlink();
        _free.add(slot);
      }
      slot = next;
    }
  }
}
