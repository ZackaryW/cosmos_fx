import 'dart:math' as math;

/// Phase in radians sampled from scene time. Rate changes keep the current pose.
class MotionOscillator {
  MotionOscillator(this._rate);
  double _rate;
  double _origin = 0, _anchor = 0;

  double angle(double seconds) => _origin + (seconds - _anchor) * _rate;

  void configure(double seconds, double radiansPerSecond, double loopSeconds) {
    var next = radiansPerSecond;
    if (loopSeconds > 0 && next > 0) {
      final cycles = math.max(1, (next * loopSeconds / (2 * math.pi)).round());
      next = cycles * (2 * math.pi / loopSeconds);
    }
    if (_rate == next) return;
    _origin = angle(seconds);
    _anchor = seconds;
    _rate = next;
  }
}

/// Tracks phase independently of transient render passes and artwork leases.
class NebulaMotionTimeline {
  final flow = MotionOscillator(.11);
  final local = <String, MotionOscillator>{};
}
