import 'package:flutter/foundation.dart';

enum FxClockEvent { advance, seek, playback }

/// A caller-driven timeline. Each notification describes one operation.
class FxClock extends ChangeNotifier {
  Duration _position = Duration.zero, _delta = Duration.zero;
  bool _paused = false;
  FxClockEvent _event = FxClockEvent.seek;
  Duration get position => _position;
  Duration get delta => _delta;
  bool get paused => _paused;
  FxClockEvent get event => _event;

  void advance(Duration delta) {
    if (delta.isNegative) throw ArgumentError.value(delta);
    if (_paused) return;
    _delta = delta;
    _position += delta;
    _event = FxClockEvent.advance;
    notifyListeners();
  }

  void seek(Duration position) {
    _position = position;
    _event = FxClockEvent.seek;
    notifyListeners();
  }

  void setPaused(bool value) {
    if (_paused == value) return;
    _paused = value;
    _event = FxClockEvent.playback;
    notifyListeners();
  }
}
