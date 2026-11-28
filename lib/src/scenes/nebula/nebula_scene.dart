import 'package:flutter/widgets.dart';
import '../../../engine.dart';
import 'artwork.dart';
import 'layers.dart';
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

  /// Optional seed-to-asset-directory mapping produced by tool/bake_nebula.dart.
  /// Unlisted seeds are generated at runtime.
  final Map<int, String> bakedSeeds;
  @override
  State<NebulaScene> createState() => _NebulaSceneState();
}

class _NebulaSceneState extends State<NebulaScene> {
  NebulaArtwork? _current, _pending;
  NebulaComposition? _model;
  final _phase = NebulaPhase();
  Object? _error;
  int _request = 0;
  @override
  void initState() {
    super.initState();
    _phase.setRate(0, widget.speed);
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
      final model = NebulaComposition(
          art, widget.seed, widget.density, widget.palette,
          timeline: _phase);
      _style(model);
      model.scene.seek(_model?.scene.position ?? Duration.zero);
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
    if (widget.theme != oldWidget.theme ||
        widget.palette != oldWidget.palette ||
        widget.density != oldWidget.density) _style(model);
    model.scene.invalidate();
  }

  void _style(NebulaComposition model) {
    final theme = widget.theme, palette = widget.palette;
    model.stars.density = widget.density;
    model.stars.tint = palette.stars;
    model.gas.setGradient(palette.gradient, palette.gas, theme.exposure);
    model.setCrispness(palette.rim,
        gas: theme.gasCrispness,
        dust: theme.dustCrispness,
        rim: theme.rimCrispness);
    model.dust.setTint(palette.dust);
    model.rim.setOpacity(theme.rimStrength);
    model.dust.setOpacity(theme.dustStrength);
    for (final layer in [model.gas, model.rim, model.dust]) {
      layer.setMotion(theme.motion);
    }
  }

  @override
  void dispose() {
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
                    paused: widget.paused || widget.speed == 0));
  }
}
