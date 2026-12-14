import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

/// Зберігає скриншоти поверхні Flutter у screenshots/`NAME`.png.
Future<void> main() => integrationDriver(
      onScreenshot: (name, bytes, [args]) async {
        final dir = Directory('screenshots')..createSync(recursive: true);
        File('${dir.path}/$name.png').writeAsBytesSync(bytes);
        return true;
      },
    );
