import 'dart:io';
import 'package:flutter/services.dart';

class _ExampleBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(await File('example/nebula_web/$key').readAsBytes());
}

final AssetBundle testBundle = _ExampleBundle();
