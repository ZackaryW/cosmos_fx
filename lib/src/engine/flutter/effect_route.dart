import '../scene/layer.dart';
import '../scene/scene.dart';
import 'scene_view.dart';
import 'package:flutter/widgets.dart';

/// Creates a route that paints a Cosmos layer over the page handoff.
///
/// [createLayer] supplies a fresh layer for each flight. Its sample position
/// follows route progress from zero to one second, independently of [duration].
/// A pop retraces the same positions. Use a deterministic layer factory when
/// the return flight should match the outbound flight.
/// [tapToFinishWithin] caps remaining travel time after a tap in either direction.
/// [respectReducedMotion] settles travel when the system disables animations.
PageRoute<T> effectRoute<T>({
  RouteSettings? settings,
  required WidgetBuilder destination,
  required FxLayer Function() createLayer,
  required Duration duration,
  Duration? reverseDuration,
  Duration? tapToFinishWithin,
  bool respectReducedMotion = false,
}) =>
    _EffectRoute<T>(
      settings: settings,
      destination: destination,
      createLayer: createLayer,
      duration: duration,
      reverseDuration: reverseDuration ?? duration,
      tapToFinishWithin: tapToFinishWithin,
      respectReducedMotion: respectReducedMotion,
    );

class _MotionObserver with WidgetsBindingObserver {
  _MotionObserver(this.onChanged);
  final VoidCallback onChanged;

  @override
  void didChangeAccessibilityFeatures() => onChanged();
}

class _EffectRoute<T> extends PageRouteBuilder<T> {
  _EffectRoute({
    super.settings,
    required WidgetBuilder destination,
    required this.createLayer,
    required Duration duration,
    required Duration reverseDuration,
    required this.tapToFinishWithin,
    required this.respectReducedMotion,
  })  : assert(tapToFinishWithin == null || !tapToFinishWithin.isNegative),
        super(
          pageBuilder: (context, _, __) => destination(context),
          transitionDuration: duration,
          reverseTransitionDuration: reverseDuration,
        );

  final FxLayer Function() createLayer;
  final Duration? tapToFinishWithin;
  final bool respectReducedMotion;
  late final _observer = _MotionObserver(_syncMotion);
  bool _shortened = false;

  bool get _reduceMotion =>
      respectReducedMotion &&
      WidgetsBinding
          .instance.platformDispatcher.accessibilityFeatures.disableAnimations;

  @override
  void install() {
    super.install();
    if (respectReducedMotion) WidgetsBinding.instance.addObserver(_observer);
  }

  @override
  TickerFuture didPush() {
    controller!.duration = _reduceMotion ? Duration.zero : transitionDuration;
    return super.didPush();
  }

  @override
  bool didPop(T? result) {
    _shortened = false;
    controller!.reverseDuration =
        _reduceMotion ? Duration.zero : reverseTransitionDuration;
    return super.didPop(result);
  }

  void _syncMotion() {
    final flight = controller!;
    if (_reduceMotion && flight.isAnimating) {
      flight.value = flight.status == AnimationStatus.reverse ? 0 : 1;
    }
  }

  void _fastForward() {
    final flight = controller!;
    if (_shortened || !flight.isAnimating) return;
    final returning = flight.status == AnimationStatus.reverse;
    final remaining = returning
        ? reverseTransitionDuration * flight.value
        : transitionDuration * (1 - flight.value);
    final limit = tapToFinishWithin!;
    if (remaining <= limit) return;
    _shortened = true;
    if (returning) {
      flight.animateBack(0, duration: limit);
    } else {
      flight.animateTo(1, duration: limit);
    }
  }

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    final p = animation.value;
    return Stack(fit: StackFit.expand, children: [
      IgnorePointer(
        ignoring: p < 1,
        child: Opacity(
          opacity:
              Curves.easeInOut.transform(((p - .44) / .40).clamp(0.0, 1.0)),
          child: child,
        ),
      ),
      if (p > 0 && p < 1)
        IgnorePointer(
            child: _RouteScene(progress: p, createLayer: createLayer)),
      if (tapToFinishWithin != null && controller!.isAnimating)
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _fastForward,
        ),
    ]);
  }

  @override
  void dispose() {
    if (respectReducedMotion) WidgetsBinding.instance.removeObserver(_observer);
    super.dispose();
  }
}

class _RouteScene extends StatefulWidget {
  const _RouteScene({required this.progress, required this.createLayer});
  final double progress;
  final FxLayer Function() createLayer;
  @override
  State<_RouteScene> createState() => _RouteSceneState();
}

class _RouteSceneState extends State<_RouteScene> {
  late final FxScene scene = FxScene([widget.createLayer()]);
  void _sample() {
    final time = Duration(
        microseconds:
            (widget.progress * Duration.microsecondsPerSecond).round());
    if (time != scene.position) scene.seek(time);
  }

  @override
  void initState() {
    super.initState();
    _sample();
  }

  @override
  void didUpdateWidget(_RouteScene old) {
    super.didUpdateWidget(old);
    _sample();
  }

  @override
  Widget build(BuildContext context) => FxSceneView(scene: scene, paused: true);
  @override
  void dispose() {
    scene.dispose();
    super.dispose();
  }
}
