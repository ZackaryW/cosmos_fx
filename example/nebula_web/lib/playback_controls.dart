import 'package:flutter/material.dart';

class PlaybackControls extends StatelessWidget {
  const PlaybackControls(
      {super.key,
      required this.seed,
      required this.speed,
      required this.paused,
      required this.baked,
      required this.onSeed,
      required this.onSpeed,
      required this.onPause});
  final int seed;
  final double speed;
  final bool paused, baked;
  final ValueChanged<int> onSeed;
  final ValueChanged<double> onSpeed;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) => Column(children: [
        ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Seed'),
            subtitle: Text(baked ? 'Baked artwork' : 'Live artwork'),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(
                  tooltip: 'Previous seed',
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => onSeed(seed - 1)),
              Text('$seed'),
              IconButton(
                  tooltip: 'Next seed',
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => onSeed(seed + 1)),
            ])),
        Row(children: [
          const Expanded(child: Text('Playback')),
          DropdownButton<double>(
              value: speed,
              items: const [
                DropdownMenuItem(value: .5, child: Text('0.5×')),
                DropdownMenuItem(value: 1, child: Text('1×')),
                DropdownMenuItem(value: 2, child: Text('2×')),
              ],
              onChanged: (v) {
                if (v != null) onSpeed(v);
              }),
          IconButton(
              tooltip: paused ? 'Resume animation' : 'Pause animation',
              onPressed: onPause,
              icon: Icon(
                  paused ? Icons.play_arrow_rounded : Icons.pause_rounded)),
        ]),
        const Divider(),
      ]);
}
