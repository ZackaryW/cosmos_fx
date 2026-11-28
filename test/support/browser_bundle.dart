import 'dart:ui_web' as web;
import 'package:flutter/services.dart';

/// Web unit tests do not install the VM harness's mock flutter/assets channel.
class _BrowserBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => web.assetManager.load(key);
}

final AssetBundle testBundle = _BrowserBundle();
