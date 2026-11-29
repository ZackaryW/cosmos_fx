import 'dart:ui' as ui;
import 'package:cosmos_fx/engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Probe extends FxLayer {
  final samples = <Duration>[];
  int advances = 0;
  @override
  void sample(Duration position) => samples.add(position);
  @override
  bool get animating => true;
  @override
  void advance(Duration delta, List<Object> input) => advances++;
  @override
  void paint(ui.Canvas canvas, ui.Size size) {}
}

void main() {
  testWidgets('route progress is the only driver on push, pop and interruption',
      (tester) async {
    final nav = GlobalKey<NavigatorState>();
    final probes = <_Probe>[];
    MaterialApp app() => MaterialApp(
        navigatorKey: nav, home: const Scaffold(body: Text('Departure')));
    await tester.pumpWidget(app());
    Future<String?> depart() => nav.currentState!.push(effectRoute<String>(
        settings: const RouteSettings(name: '/orbit'),
        destination: (_) => const Scaffold(body: Text('Orbit')),
        createLayer: () {
          final probe = _Probe();
          probes.add(probe);
          return probe;
        },
        duration: const Duration(seconds: 1)));
    depart();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(probes.single.samples.last, const Duration(milliseconds: 250));
    final n = probes.single.samples.length;
    await tester.pump();
    expect(probes.single.samples.length, n);
    await tester.pump(const Duration(milliseconds: 250));
    expect(probes.single.samples.length, n + 1);
    nav.currentState!.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(probes.single.samples.last, const Duration(milliseconds: 250));
    await tester.pumpAndSettle();
    expect(find.byType(FxSceneView), findsNothing);
    expect(find.text('Departure'), findsOneWidget);
    final firstSamples = probes.single.samples.length;
    final result = depart();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('Orbit'), findsOneWidget);
    expect(find.byType(FxSceneView), findsNothing);
    nav.currentState!.pop('landed');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(probes.last.samples.last, const Duration(milliseconds: 750));
    await tester.pumpAndSettle();
    expect(await result, 'landed');
    expect(probes.first.samples.length, firstSamples);
    expect(probes.every((probe) => probe.advances == 0), isTrue);
    expect(tester.binding.transientCallbackCount, 0);
  });
}
