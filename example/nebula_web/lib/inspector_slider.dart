import 'package:flutter/material.dart';

class InspectorSlider extends StatefulWidget {
  const InspectorSlider(
      {super.key,
      required this.label,
      required this.value,
      required this.min,
      required this.max,
      required this.onChanged,
      this.onRelease = false});
  final String label;
  final double value, min, max;
  final ValueChanged<double> onChanged;
  final bool onRelease;
  @override
  State<InspectorSlider> createState() => _InspectorSliderState();
}

class _InspectorSliderState extends State<InspectorSlider> {
  double? draft;
  @override
  Widget build(BuildContext context) {
    final v = draft ?? widget.value;
    return Row(children: [
      SizedBox(width: 76, child: Text(widget.label)),
      Expanded(
          child: Slider(
              value: v,
              min: widget.min,
              max: widget.max,
              semanticFormatterCallback: (value) =>
                  '${widget.label} ${value.toStringAsFixed(2)}',
              onChanged: (value) {
                if (widget.onRelease) {
                  setState(() => draft = value);
                } else {
                  widget.onChanged(value);
                }
              },
              onChangeEnd: (value) {
                if (widget.onRelease) {
                  setState(() => draft = null);
                  widget.onChanged(value);
                }
              })),
      SizedBox(
          width: 34,
          child: Text(v.toStringAsFixed(widget.max > 10 ? 0 : 2),
              textAlign: TextAlign.end))
    ]);
  }
}
