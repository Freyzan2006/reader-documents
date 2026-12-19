import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../../application/documents_providers.dart';

class DocumentGestureHintBanner extends ConsumerStatefulWidget {
  const DocumentGestureHintBanner({this.swipe = true, super.key});

  final bool swipe;

  @override
  ConsumerState<DocumentGestureHintBanner> createState() =>
      _DocumentGestureHintBannerState();
}

class _DocumentGestureHintBannerState
    extends ConsumerState<DocumentGestureHintBanner> {
  static const _duration = Duration(seconds: 7);

  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _dismiss() {
    _timer?.cancel();
    _timer = null;
    ref.read(gestureHintSeenProvider.notifier).markSeen();
  }

  void _updateTimer({required bool visible}) {
    if (!visible) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    _timer ??= Timer(_duration, _dismiss);
  }

  @override
  Widget build(BuildContext context) {
    final seen = ref.watch(gestureHintSeenProvider).value ?? true;
    final visible = !seen && TickerMode.valuesOf(context).enabled;
    _updateTimer(visible: visible);
    if (seen) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context)!;
    return AppHintCard(
      icon: AppIcons.mousePointerClick,
      text: l10n.gestureHintLongPress,
      subtitle: widget.swipe ? l10n.gestureHintSwipe : null,
      dismissLabel: l10n.cancel,
      onDismiss: _dismiss,
    );
  }
}
