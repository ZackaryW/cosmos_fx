import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import '../scene/scene.dart';
import '../timing/clock.dart';

class FxSceneView extends StatefulWidget {
  const FxSceneView(
      {super.key, required this.scene, this.clock, this.paused = false});
  final FxScene scene;
  final FxClock? clock;

  /// Suspends the internal ticker. For an external clock, use FxClock.setPaused.
  final bool paused;
  @override
  State<FxSceneView> createState() => _FxSceneViewState();
}

class _FxSceneViewState extends State<FxSceneView>
    with SingleTickerProviderStateMixin {
  Ticker? _ticker;
  Duration? _last;
  bool _enabled = false;
  @override
  void initState() {
    super.initState();
    _attach();
  }

  void _attach() {
    final clock = widget.clock;
    if (clock != null) {
      widget.scene.seek(clock.position);
      clock.addListener(_external);
    }
    widget.scene.addListener(_sync);
  }

  void _external() {
    final clock = widget.clock!;
    switch (clock.event) {
      case FxClockEvent.advance:
        widget.scene.advance(clock.delta);
      case FxClockEvent.seek:
        widget.scene.seek(clock.position);
      case FxClockEvent.playback:
        break;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _enabled = TickerMode.valuesOf(context).enabled;
    _sync();
  }

  @override
  void didUpdateWidget(FxSceneView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.clock != widget.clock || oldWidget.scene != widget.scene) {
      oldWidget.clock?.removeListener(_external);
      oldWidget.scene.removeListener(_sync);
      _last = null;
      _attach();
    }
    _sync();
  }

  void _sync() {
    final run = widget.clock == null &&
        !widget.paused &&
        _enabled &&
        widget.scene.animating;
    if (run) {
      final ticker = _ticker ??= createTicker(_tick);
      if (!ticker.isActive) {
        _last = null;
        ticker.start();
      }
    } else if (_ticker?.isActive ?? false) {
      _ticker!.stop();
      _last = null;
    }
  }

  void _tick(Duration now) {
    final delta = now - (_last ?? now);
    _last = now;
    widget.scene.advance(delta);
  }

  @override
  void dispose() {
    widget.scene.removeListener(_sync);
    widget.clock?.removeListener(_external);
    _ticker?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
      child: CustomPaint(
          painter: _ScenePainter(widget.scene),
          child: const SizedBox.expand()));
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.scene) : super(repaint: scene);
  final FxScene scene;
  @override
  void paint(Canvas canvas, Size size) => scene.paint(canvas, size);
  @override
  bool shouldRepaint(_ScenePainter old) => old.scene != scene;
}
