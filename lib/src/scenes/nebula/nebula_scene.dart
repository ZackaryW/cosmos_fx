import 'package:flutter/widgets.dart';
import '../../../engine.dart';
import 'artwork.dart';
import 'layers.dart';
import 'motion.dart';
import 'composition.dart';
import 'manager.dart';
import 'theme.dart';
import 'generator.dart';

/// A seed-generated nebula. Density ranges from zero to one.
class NebulaScene extends StatefulWidget {
  const NebulaScene(
      {super.key,
      int? seed,
      double? density,
      double? speed,
      this.paused = false,
      this.manager,
      NebulaPalette? palette,
      this.theme = NebulaTheme.orion,
      this.bakedRecipe = NebulaRecipe.orion,
      this.bakedSeeds = const {}})
      : _seed = seed,
        _density = density,
        _speed = speed,
        _palette = palette,
        assert(density == null || density >= 0 && density <= 1),
        assert(speed == null || speed >= 0 && speed < double.infinity);
  final NebulaTheme theme;
  final NebulaRecipe bakedRecipe;
  final int? _seed;
  final double? _density, _speed;
  final NebulaPalette? _palette;
  int get seed => _seed ?? theme.seed;
  double get density => _density ?? theme.density;
  double get speed => _speed ?? theme.speed;
  NebulaPalette get palette => _palette ?? theme.palette;
  final bool paused;
  final NebulaSceneManager? manager;

  /// Optional seed-to-asset-directory mapping produced by tool/bake_nebula.dart.
  /// Unlisted seeds are generated at runtime.
  final Map<int, String> bakedSeeds;
  @override
  State<NebulaScene> createState() => _NebulaSceneState();
}

class _NebulaSceneState extends State<NebulaScene> {
  NebulaArtwork? _current, _pending;
  NebulaComposition? _model;
  final _motion = NebulaMotionTimeline();
  final _phase = NebulaPhase();
  Object? _error;
  int _request = 0;
  @override
  void initState() {
    super.initState();
    _phase.setRate(0, widget.speed);
    widget.manager?.addListener(_managerChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _select();
  }

  void _select() {
    final directory = widget.theme.recipe == widget.bakedRecipe
        ? widget.bakedSeeds[widget.seed]
        : null;
    final art = NebulaArtwork.acquire(widget.seed,
        recipe: widget.theme.recipe,
        directory: directory,
        bundle: directory == null ? null : DefaultAssetBundle.of(context));
    if (art == _pending) {
      art.release();
      return;
    }
    final request = ++_request;
    _pending?.release();
    _pending = null;
    _error = null;
    if (art == _current) {
      art.release();
      return;
    }
    _pending = art;
    _load(art, request);
  }

  Future<void> _load(NebulaArtwork art, int request) async {
    try {
      await art.ready;
      if (!mounted || request != _request) return;
      final model = NebulaComposition(art, widget.seed,
          timeline: _phase, motionTimeline: _motion);
      model.scene.seek(_model?.scene.position ?? Duration.zero);
      _style(model);
      final oldModel = _model, oldArt = _current;
      setState(() {
        _current = art;
        _pending = null;
        _model = model;
      });
      // The mounted view can still tick the old scene before its next build.
      if (oldModel != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          oldModel.dispose();
          oldArt!.release();
        });
      }
    } catch (error, stack) {
      if (!mounted || request != _request) return;
      _pending = null;
      art.release();
      FlutterError.reportError(FlutterErrorDetails(
          exception: error, stack: stack, library: 'cosmos_fx'));
      setState(() => _error = error);
    }
  }

  @override
  void didUpdateWidget(NebulaScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.manager != widget.manager) {
      oldWidget.manager?.removeListener(_managerChanged);
      widget.manager?.addListener(_managerChanged);
    }
    final model = _model;
    if (widget.speed != oldWidget.speed) {
      _phase.setRate(
          (model?.scene.position.inMicroseconds ?? 0) / 1e6, widget.speed);
    }
    if (widget.theme.recipe != oldWidget.theme.recipe ||
        widget.bakedRecipe != oldWidget.bakedRecipe ||
        widget.seed != oldWidget.seed ||
        widget.bakedSeeds[widget.seed] != oldWidget.bakedSeeds[oldWidget.seed])
      _select();
    if (model == null) return;
    if (widget.manager != oldWidget.manager ||
        widget.theme != oldWidget.theme ||
        widget.palette != oldWidget.palette ||
        widget.density != oldWidget.density) _style(model);
    model.scene.invalidate();
  }

  void _managerChanged() {
    final model = _model;
    if (model != null) _style(model);
  }

  void _style(NebulaComposition model) => model.configure(
      widget.manager?.layers ?? NebulaSceneManager.orion,
      widget.theme,
      widget.palette,
      widget.density);

  @override
  void dispose() {
    widget.manager?.removeListener(_managerChanged);
    _request++;
    _model?.dispose();
    _current?.release();
    _pending?.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final model = _model;
    return ColoredBox(
        color: const Color(0xff050510),
        child: _error != null
            ? ErrorWidget(_error!)
            : model == null
                ? const SizedBox.expand()
                : FxSceneView(
                    scene: model.scene,
                    tabReturn: widget.theme.tabReturn,
                    paused: widget.paused || widget.speed == 0));
  }
}
