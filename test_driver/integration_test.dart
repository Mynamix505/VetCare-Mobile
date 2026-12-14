import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

/// Зберігає два варіанти кожного скриншота в screenshots/:
/// `NAME.png` – поверхня Flutter, `NAME_device.png` – екран пристрою з рядком стану (adb screencap).
Future<void> main() => integrationDriver(
      onScreenshot: (name, bytes, [args]) async {
        final dir = Directory('screenshots')..createSync(recursive: true);
        File('${dir.path}/$name.png').writeAsBytesSync(bytes);
        final device = await Process.run('adb', ['exec-out', 'screencap', '-p'],
            stdoutEncoding: null);
        if (device.exitCode == 0) {
          File('${dir.path}/${name}_device.png')
              .writeAsBytesSync(device.stdout as List<int>);
        }
        return true;
      },
    );
