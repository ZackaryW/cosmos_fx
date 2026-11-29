import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:cosmos_fx/engine.dart';
import 'package:flutter/material.dart';
import 'pool_meter.dart';
import 'sparkle_layer.dart';
import 'sparkle_sprite.dart';

void main() => runApp(MaterialApp(
      title: 'Cosmos FX · Sparkle pool',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
          brightness: Brightness.dark,
          fontFamily: 'Roboto',
          useMaterial3: true),
      home: const SparkleDemo(),
    ));

class SparkleDemo extends StatefulWidget {
  const SparkleDemo({super.key});
  @override
  State<SparkleDemo> createState() => _SparkleDemoState();
}

class _SparkleDemoState extends State<SparkleDemo> {
  late final ui.Image sprite = createSparkleSprite();
  late final layer = SparkleLayer(sprite);
  late final scene = FxScene([layer]);
  int? pointer;

  void _end(PointerEvent event) {
    if (pointer == event.pointer) pointer = null;
  }

  @override
  void dispose() {
    scene.dispose();
    layer.dispose();
    sprite.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: const Color(0xff13121a),
      body: SafeArea(child: LayoutBuilder(builder: (context, box) {
        final compact = box.maxWidth < 600;
        final inset = compact ? 16.0 : 32.0;
        return SingleChildScrollView(
            child: Center(
                child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1160),
          child: SizedBox(
            height: math.max(box.maxHeight, compact ? 480 : 420),
            child: Padding(
                padding: EdgeInsets.all(inset),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Sparkle pool',
                        style: TextStyle(
                            fontSize: compact ? 30 : 46,
                            height: 1.1,
                            letterSpacing: -1.6)),
                    const SizedBox(height: 6),
                    const Text(
                        'Drag across the canvas. After the sparkles fade, draw again to reuse the slots.',
                        style:
                            TextStyle(color: Color(0xffcfc5d8), fontSize: 16)),
                    const SizedBox(height: 18),
                    Expanded(
                        child: DecoratedBox(
                            decoration: BoxDecoration(
                                border:
                                    Border.all(color: const Color(0xff504554)),
                                borderRadius: BorderRadius.circular(14)),
                            child: Padding(
                                padding: const EdgeInsets.all(1),
                                child: ClipRRect(
                                    borderRadius: BorderRadius.circular(13),
                                    child: MouseRegion(
                                        cursor: SystemMouseCursors.precise,
                                        child: Listener(
                                          key:
                                              const ValueKey('drawing-surface'),
                                          behavior: HitTestBehavior.opaque,
                                          onPointerDown: (e) {
                                            if (pointer != null) return;
                                            pointer = e.pointer;
                                            scene.enqueue(StrokePoint(
                                                e.localPosition,
                                                startsStroke: true));
                                          },
                                          onPointerMove: (e) {
                                            if (pointer == e.pointer)
                                              scene.enqueue(
                                                  StrokePoint(e.localPosition));
                                          },
                                          onPointerUp: _end,
                                          onPointerCancel: _end,
                                          child: Stack(
                                              fit: StackFit.expand,
                                              children: [
                                                const RepaintBoundary(
                                                    child: CustomPaint(
                                                        painter: _Grid())),
                                                FxSceneView(scene: scene),
                                              ]),
                                        )))))),
                    const SizedBox(height: 18),
                    ValueListenableBuilder<PoolCounts>(
                        valueListenable: layer.counts,
                        builder: (_, counts, __) => PoolMeter(counts: counts)),
                  ],
                )),
          ),
        )));
      })));
}

class _Grid extends CustomPainter {
  const _Grid();
  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
        bounds,
        Paint()
          ..shader = const RadialGradient(
                  center: Alignment(-.35, -.2),
                  radius: 1.1,
                  colors: [Color(0xff262134), Color(0xff13131e)])
              .createShader(bounds));
    final dot = Paint()..color = const Color(0xff40394b);
    for (double y = 16; y < size.height; y += 24) {
      for (double x = 16; x < size.width; x += 24) {
        canvas.drawCircle(Offset(x, y), .85, dot);
      }
    }
  }

  @override
  bool shouldRepaint(_Grid oldDelegate) => false;
}
