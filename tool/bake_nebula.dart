import 'dart:io';
import 'package:cosmos_fx/src/scenes/nebula/generator.dart';
import 'package:image/image.dart' as img;

/// dart run tool/bake_nebula.dart SEED OUTPUT_DIRECTORY
void main(List<String> arguments) {
  if ((arguments.length != 2 &&
          arguments.length != 5 &&
          arguments.length != 6) ||
      int.tryParse(arguments.first) == null) {
    stderr.writeln(
        'Usage: dart run tool/bake_nebula.dart SEED OUTPUT_DIRECTORY [SPREAD TURBULENCE FILAMENTS [EDGE_DETAIL]]');
    exitCode = 64;
    return;
  }
  double setting(int index, double min, double max) {
    final n = double.tryParse(arguments[index]);
    if (n == null || !n.isFinite || n < min || n > max)
      throw FormatException(
          'Expected a value from $min to $max', arguments[index]);
    return n;
  }

  final seed = int.parse(arguments.first), out = Directory(arguments[1]);
  late final NebulaRecipe recipe;
  try {
    recipe = arguments.length == 2
        ? NebulaRecipe.orion
        : NebulaRecipe(
            spread: setting(2, .65, 1.5),
            turbulence: setting(3, 0, 2),
            filaments: setting(4, 0, 2),
            edgeDetail: arguments.length == 6 ? setting(5, 0, 2) : 1);
  } on FormatException catch (error) {
    stderr.writeln(error);
    exitCode = 64;
    return;
  }
  final generator = NebulaGenerator(seed, recipe: recipe);
  for (var row = 0; row < generator.height; row++) {
    generator.projectRow(row);
  }
  for (var row = 0; row < generator.height; row++) {
    generator.generateRow(row);
  }
  out.createSync(recursive: true);
  final sprites = {
    'gas': generator.gas,
    'rim': generator.rim,
    'dust': generator.dust,
    'stars': generator.starAtlas()
  };
  for (final entry in sprites.entries) {
    final p = entry.value;
    final image = img.Image.fromBytes(
        width: p.width, height: p.height, bytes: p.rgba.buffer, numChannels: 4);
    final file = File('${out.path}/${entry.key}.png');
    file.writeAsBytesSync(img.encodePng(image, level: 6));
    stdout.writeln(
        '${file.path}  ${p.width} x ${p.height}  ${file.lengthSync()} bytes');
  }
}
