import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/core/ui_kit/tokens/app_radius.dart';
import 'package:reader_documents/features/settings/data/app_settings.dart';
import 'package:reader_documents/features/settings/data/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const repository = SettingsRepository();

  test('corners stay rounded until the user picks sharp', () async {
    SharedPreferences.setMockInitialValues({});

    expect((await repository.load()).corners, AppCornerStyle.rounded);
  });

  test('sharp corners survive a restart and remove every radius', () async {
    SharedPreferences.setMockInitialValues({});

    await repository.save(
      AppSettings.defaults.copyWith(corners: AppCornerStyle.sharp),
    );
    final corners = (await repository.load()).corners;

    expect(corners, AppCornerStyle.sharp);
    expect(AppRadii.of(corners).pill, BorderRadius.zero);
  });
}
