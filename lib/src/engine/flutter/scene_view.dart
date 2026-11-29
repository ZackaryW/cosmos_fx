import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import '../scene/scene.dart';
import '../timing/clock.dart';

/// Controls how an internally driven scene handles time spent offscreen.
enum FxTabReturn { resume, catchUp }

class FxSceneView extends StatefulWidget {
  const FxSceneView(
      {super.key,
      required this.scene,
      this.clock,
      this.paused = false,
      this.tabReturn});
  final FxScene scene;
  final FxClock? clock;

  /// Null keeps the host ticker's normal platform behavior.
  final FxTabReturn? tabReturn;

  /// Suspends the internal ticker. For an external clock, use FxClock.setPaused.
  final bool paused;
  @override
  State<FxSceneView> createState() => _FxSceneViewState();
}

class _FxSceneViewState extends State<FxSceneView>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  Ticker? _ticker;
  Duration? _last;
  bool _enabled = false;
  bool _hidden = false;
  Duration? _lastFrame, _catchUpFrom;

  bool _isHidden(AppLifecycleState? state) =>
      state == AppLifecycleState.hidden || state == AppLifecycleState.paused;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final hidden = _isHidden(state);
    if (_hidden == hidden) return;
    _hidden = hidden;
    if (hidden &&
        widget.tabReturn == FxTabReturn.catchUp &&
        (_ticker?.isActive ?? false)) {
      _catchUpFrom ??= _lastFrame;
    }
    _sync();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _hidden = _isHidden(WidgetsBinding.instance.lifecycleState);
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
    // Flutter 3.27 also subscribes this context to inherited ticker changes.
    // ignore: deprecated_member_use
    _enabled = TickerMode.of(context);
    _sync();
  }

  @override
  void didUpdateWidget(FxSceneView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.clock != widget.clock || oldWidget.scene != widget.scene) {
      oldWidget.clock?.removeListener(_external);
      oldWidget.scene.removeListener(_sync);
      _last = null;
      _catchUpFrom = null;
      _lastFrame = null;
      _attach();
    }
    _sync();
  }

  void _sync() {
    final active = widget.clock == null &&
        !widget.paused &&
        _enabled &&
        widget.scene.animating;
    if (!active || widget.tabReturn != FxTabReturn.catchUp) _catchUpFrom = null;
    final run = active && (widget.tabReturn == null || !_hidden);
    if (run) {
      final ticker = _ticker ??= createTicker(_tick);
      if (!ticker.isActive) {
        _last = null;
        _lastFrame = null;
        ticker.start();
      }
    } else if (_ticker?.isActive ?? false) {
      _ticker!.stop();
      _last = null;
    }
  }

  void _tick(Duration now) {
    final frame = SchedulerBinding.instance.currentSystemFrameTimeStamp;
    final from = _catchUpFrom;
    final delta = from == null ? now - (_last ?? now) : frame - from;
    _catchUpFrom = null;
    _lastFrame = frame;
    _last = now;
    widget.scene.advance(delta);
  }

  @override
  void dispose() {
    widget.scene.removeListener(_sync);
    widget.clock?.removeListener(_external);
    WidgetsBinding.instance.removeObserver(this);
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
