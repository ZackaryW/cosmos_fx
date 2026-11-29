import 'package:flutter/material.dart';
import 'sparkle_layer.dart';

class PoolMeter extends StatelessWidget {
  const PoolMeter({super.key, required this.counts});
  final PoolCounts counts;
  static const gold = Color(0xffffd29a);
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          _Metric('Active', counts.active),
          _Metric('Allocated', counts.allocated),
          const _Metric('Capacity', SparkleLayer.capacity),
        ]),
        const SizedBox(height: 12),
        ExcludeSemantics(
            child: Row(children: [
          for (var i = 0; i < SparkleLayer.capacity; i++)
            Expanded(
                child: Container(
                    height: 8,
                    margin: EdgeInsets.only(
                        right: i == SparkleLayer.capacity - 1 ? 0 : 3),
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        border: Border.all(
                            color: i < counts.allocated
                                ? gold
                                : const Color(0xff484151)),
                        color: counts.mask & (1 << i) != 0
                            ? gold
                            : Colors.transparent))),
        ])),
        const SizedBox(height: 8),
        const Text(
            'Each cell is one slot. Filled slots are active. Gold outlines are ready for reuse.',
            style: TextStyle(color: Color(0xffcfc5d8), fontSize: 13)),
      ]);
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value);
  final String label;
  final int value;
  @override
  Widget build(BuildContext context) => Expanded(
      child: Semantics(
          label: '$label $value',
          excludeSemantics: true,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label,
                style: const TextStyle(color: Color(0xffcfc5d8), fontSize: 13)),
            Text('$value',
                style: const TextStyle(
                    fontSize: 30,
                    height: 1.2,
                    fontFeatures: [FontFeature.tabularFigures()])),
          ])));
}
