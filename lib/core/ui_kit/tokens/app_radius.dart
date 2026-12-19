import 'package:flutter/widgets.dart';

enum AppCornerStyle { rounded, sharp }

@immutable
final class AppRadii {
  const AppRadii._(this._scale);

  static const rounded = AppRadii._(1);
  static const sharp = AppRadii._(0);

  static AppRadii of(AppCornerStyle style) => switch (style) {
    AppCornerStyle.rounded => rounded,
    AppCornerStyle.sharp => sharp,
  };

  final double _scale;

  BorderRadius get xs => circular(4);
  BorderRadius get sm => circular(8);
  BorderRadius get md => circular(12);
  BorderRadius get lg => circular(20);
  BorderRadius get pill => circular(999);

  BorderRadius circular(double radius) =>
      BorderRadius.all(Radius.circular(radius * _scale));

  @override
  bool operator ==(Object other) => other is AppRadii && other._scale == _scale;

  @override
  int get hashCode => _scale.hashCode;
}
