/// Immutable prepared samples. Times are in seconds.
class KeyframeTrack {
  KeyframeTrack(List<double> times, List<List<double>> values)
      : _times = List.unmodifiable(times),
        _values =
            List.unmodifiable(values.map((v) => List<double>.unmodifiable(v))) {
    if (times.isEmpty ||
        times.length != values.length ||
        values.first.isEmpty) {
      throw ArgumentError('Supply one nonempty row per key');
    }
    for (var i = 0; i < times.length; i++) {
      if (!times[i].isFinite ||
          (i > 0 && times[i] <= times[i - 1]) ||
          values[i].length != width ||
          !values[i].every((v) => v.isFinite)) {
        throw ArgumentError(
            'Keys must be ordered and rows finite with equal width');
      }
    }
  }

  final List<double> _times;
  final List<List<double>> _values;
  int get width => _values.first.length;

  void sample(double seconds, List<double> output) {
    if (!seconds.isFinite || output.length != width)
      throw ArgumentError('Invalid sample');
    var left = 0;
    var right = _times.length - 1;
    if (seconds <= _times.first) {
      right = 0;
    } else if (seconds >= _times.last) {
      left = right;
    } else {
      while (right - left > 1) {
        final mid = (left + right) ~/ 2;
        if (_times[mid] <= seconds) {
          left = mid;
        } else {
          right = mid;
        }
      }
    }
    final fraction = left == right
        ? 0.0
        : (seconds - _times[left]) / (_times[right] - _times[left]);
    for (var i = 0; i < width; i++) {
      output[i] =
          _values[left][i] * (1 - fraction) + _values[right][i] * fraction;
    }
  }
}
