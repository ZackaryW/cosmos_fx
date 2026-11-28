// Run from the package root with the Dart SDK bundled with Flutter.
import 'dart:ffi' show Abi;
import 'dart:io';

Future<void> main(List<String> args) async {
  final bundledSdk = File(Platform.resolvedExecutable).parent.parent;
  final flutter = Directory(Platform.environment['FLUTTER_ROOT'] ??
      bundledSdk.parent.parent.parent.path);
  final createdFiles = <File>[];
  final createdDirs = <Directory>[];
  void ensureDirectory(Directory directory) {
    if (directory.existsSync()) return;
    ensureDirectory(directory.parent);
    directory.createSync();
    createdDirs.add(directory);
  }

  void stage(File source, String destination) {
    final target = File(destination);
    if (target.existsSync()) {
      throw StateError('Test fixture already exists: ${target.path}');
    }
    ensureDirectory(target.parent);
    source.copySync(target.path);
    createdFiles.add(target);
  }

  try {
    // The browser test server serves static fixtures directly. Compile the
    // same SkSL JSON asset that Flutter builds for a consuming web app.
    const shader = 'shaders/nebula_detail.frag';
    final host = Platform.isMacOS
        ? 'darwin-x64'
        : Abi.current().toString().replaceAll('_', '-');
    final engine = '${flutter.path}/bin/cache/artifacts/engine/$host';
    final temp = Directory.systemTemp.createTempSync('cosmos_shader_');
    try {
      final compiled = File('${temp.path}/detail.json');
      final compiler = Platform.isWindows ? 'impellerc.exe' : 'impellerc';
      final result = await Process.run('$engine/$compiler', [
        '--sksl',
        '--iplr',
        '--json',
        '--input=lib/$shader',
        '--input-type=frag',
        '--include=$engine/shader_lib',
        '--sl=${compiled.path}',
        '--spirv=${temp.path}/detail.spirv',
      ]);
      if (result.exitCode != 0)
        throw StateError('Shader compilation failed: ${result.stderr}');
      stage(compiled, 'test/assets/packages/cosmos_fx/$shader');
    } finally {
      temp.deleteSync(recursive: true);
    }
    // Serve the example's optional baked preset at the test asset URL.
    const preset = 'assets/presets/v2/42';
    for (final file in Directory('example/nebula_web/$preset')
        .listSync()
        .whereType<File>()) {
      stage(file, 'test/assets/$preset/${file.uri.pathSegments.last}');
    }
    if (Platform.isWindows) {
      // Flutter 3.47's test server compares a Windows path to "canvaskit/".
      // Its static handler can serve the exact same renderer from test/.
      for (final variant in ['', 'chromium/']) {
        for (final ext in ['js', 'wasm']) {
          final path = 'canvaskit/${variant}canvaskit.$ext';
          stage(File('${flutter.path}/bin/cache/flutter_web_sdk/$path'),
              'test/$path');
        }
      }
    }
    final binary = Platform.isWindows ? 'flutter.bat' : 'flutter';
    final runner = await Process.start('${flutter.path}/bin/$binary',
        ['test', '--platform', 'chrome', ...args],
        mode: ProcessStartMode.inheritStdio);
    exitCode = await runner.exitCode;
  } finally {
    for (final file in createdFiles.reversed) {
      if (file.existsSync()) file.deleteSync();
    }
    for (final dir in createdDirs.reversed) {
      if (dir.listSync().isEmpty) dir.deleteSync();
    }
  }
}
