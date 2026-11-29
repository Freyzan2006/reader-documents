import 'package:flutter/widgets.dart';

import 'button.dart';

class AppRowAction extends StatelessWidget {
  const AppRowAction({required this.label, required this.onPressed, super.key});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => AppButton(
    variant: AppButtonVariant.secondary,
    size: AppButtonSize.sm,
    mainAxisSize: MainAxisSize.min,
    onPressed: onPressed,
    child: Text(label),
  );
}
