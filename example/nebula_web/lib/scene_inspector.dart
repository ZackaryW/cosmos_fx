import 'package:cosmos_fx/scenes.dart';
import 'package:flutter/material.dart';
import 'stack_editor.dart';

class SceneInspector extends StatefulWidget {
  const SceneInspector(
      {super.key,
      required this.title,
      required this.manager,
      required this.theme,
      required this.sceneControls});
  final String title;
  final NebulaSceneManager manager;
  final NebulaTheme theme;
  final Widget sceneControls;

  @override
  State<SceneInspector> createState() => _SceneInspectorState();
}

class _SceneInspectorState extends State<SceneInspector> {
  bool open = true;
  int tab = 0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final compact = box.maxWidth < 500;
        return Stack(alignment: Alignment.topRight, children: [
          Offstage(
              offstage: !open,
              child: SizedBox(
                width: 368,
                height: (box.maxHeight * (compact ? .78 : 1)).clamp(0.0, 688.0),
                child: Material(
                  color: const Color(0xf51c1922),
                  elevation: 10,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: const BorderSide(color: Color(0xff51485a))),
                  child: Column(children: [
                    Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 6, 2),
                        child: Row(children: [
                          const Icon(Icons.blur_on, color: Color(0xffd1bbf1)),
                          const SizedBox(width: 10),
                          Expanded(
                              child: Text(widget.title,
                                  style:
                                      Theme.of(context).textTheme.titleLarge)),
                          IconButton(
                              tooltip: 'Collapse controls',
                              onPressed: () => setState(() => open = false),
                              icon: const Icon(Icons.last_page_rounded)),
                        ])),
                    Padding(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                        child: SegmentedButton<int>(
                            expandedInsets: EdgeInsets.zero,
                            showSelectedIcon: false,
                            segments: const [
                              ButtonSegment(
                                  value: 0,
                                  icon: Icon(Icons.layers_outlined, size: 17),
                                  label: Text('Layers')),
                              ButtonSegment(
                                  value: 1,
                                  icon: Icon(Icons.tune, size: 17),
                                  label: Text('Scene')),
                            ],
                            selected: {tab},
                            onSelectionChanged: (value) =>
                                setState(() => tab = value.first))),
                    const Divider(height: 1),
                    Expanded(
                        child: IndexedStack(index: tab, children: [
                      StackEditor(manager: widget.manager, theme: widget.theme),
                      widget.sceneControls,
                    ])),
                  ]),
                ),
              )),
          if (!open)
            FilledButton.tonalIcon(
                onPressed: () => setState(() => open = true),
                icon: const Icon(Icons.tune, size: 18),
                label: const Text('Controls')),
        ]);
      });
}
