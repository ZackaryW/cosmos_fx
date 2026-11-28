import 'package:cosmos_fx/engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('exact, interpolated, backward and clamped samples are isolated', () {
    final track = KeyframeTrack([
      0,
      1,
      2
    ], [
      [0],
      [4],
      [8]
    ]);
    final a = [0.0], b = [0.0];
    track.sample(3, a);
    expect(a, [8]);
    track.sample(1, b);
    expect(b, [4]);
    track.sample(.5, a);
    expect(a, [2]);
    expect(b, [4]);
    track.sample(-1, a);
    expect(a, [0]);
    KeyframeTrack([
      1
    ], [
      [42]
    ]).sample(8, b);
    expect(b, [42]);
  });
  test('reject malformed tracks at preparation', () {
    expect(() => KeyframeTrack([], []), throwsArgumentError);
    expect(
        () => KeyframeTrack([
              0,
              0
            ], [
              [0],
              [4]
            ]),
        throwsArgumentError);
    expect(
        () => KeyframeTrack([
              1,
              0
            ], [
              [0],
              [4]
            ]),
        throwsArgumentError);
    expect(
        () => KeyframeTrack([
              0,
              1
            ], [
              [0],
              [4, 5]
            ]),
        throwsArgumentError);
  });
}
