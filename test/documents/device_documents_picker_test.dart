import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/data/device/device_documents.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Android picker receives the supported-files and all-files modes',
    () async {
      const channel = MethodChannel(
        'uz.freyzan.mdocumentsmanager/device_documents',
      );
      final modes = <bool>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'pick');
        modes.add(
          (call.arguments as Map<Object?, Object?>)['showAllFiles'] == true,
        );
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      const device = AndroidDeviceDocuments();
      expect(await device.pick(), isNull);
      expect(await device.pick(showAllFiles: true), isNull);
      expect(modes, [false, true]);
    },
  );
}
