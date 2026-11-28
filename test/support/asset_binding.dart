import 'package:flutter_test/flutter_test.dart';
export 'vm_bundle.dart' if (dart.library.js_interop) 'browser_bundle.dart';

void initializeAssetTests() {
  TestWidgetsFlutterBinding.ensureInitialized();
}
