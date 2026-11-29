import 'dart:collection';

final class _Slot<T> extends LinkedListEntry<_Slot<T>> {
  _Slot(this.value);
  final T value;
}

/// Bounded reusable slots for effects that control when their particles expire.
/// Active payloads may coexist indefinitely and are visited oldest first.
/// Factory, reset, and release callbacks may update payloads. Calling a
/// mutating method on this pool from one of those callbacks throws [StateError].
class ParticleSlotPool<T> {
  ParticleSlotPool(int capacity, this._create) : _capacity = capacity {
    if (capacity < 0) throw RangeError.value(capacity);
  }
  int _capacity;
  int get capacity => _capacity;
  final T Function() _create;
  bool _inCallback = false;
  final _active = LinkedList<_Slot<T>>();
  final _free = <_Slot<T>>[];
  Iterable<T> get active => _active.map((slot) => slot.value);
  int get activeCount => _active.length;
  int get allocatedCount => _active.length + _free.length;

  void _checkCanMutate() {
    if (_inCallback)
      throw StateError('Cannot mutate a pool from its callback.');
  }

  /// Releases every active slot while keeping its payload for future emissions.
  void clear() {
    _checkCanMutate();
    while (_active.isNotEmpty) {
      _free.add(_active.first..unlink());
    }
  }

  /// Keeps the newest particles that fit and drops storage above [capacity].
  /// Increasing the capacity leaves allocation to subsequent emissions.
  void resize(int capacity) {
    _checkCanMutate();
    if (capacity < 0) throw RangeError.value(capacity);
    while (_active.length > capacity) {
      _active.first.unlink();
    }
    final spare = capacity - _active.length;
    if (_free.length > spare) _free.removeRange(spare, _free.length);
    _capacity = capacity;
  }

  /// Appends a reset payload, recycling the oldest when the pool is full.
  void emit(void Function(T value) reset) {
    _checkCanMutate();
    if (capacity == 0) return;
    _Slot<T>? slot;
    _inCallback = true;
    try {
      if (_free.isNotEmpty) {
        slot = _free.removeLast();
      } else if (_active.length == capacity) {
        slot = _active.first..unlink();
      } else {
        slot = _Slot(_create());
      }
      reset(slot.value);
    } catch (_) {
      if (slot != null) _free.add(slot);
      rethrow;
    } finally {
      _inCallback = false;
    }
    _active.add(slot);
  }

  /// Visits active payloads in emission order and recycles those matching [test].
  /// The callback can update a payload but must not modify the pool.
  void releaseWhere(bool Function(T value) test) {
    _checkCanMutate();
    _inCallback = true;
    try {
      var slot = _active.firstOrNull;
      while (slot != null) {
        final next = slot.next;
        if (test(slot.value)) {
          slot.unlink();
          _free.add(slot);
        }
        slot = next;
      }
    } finally {
      _inCallback = false;
    }
  }
}
