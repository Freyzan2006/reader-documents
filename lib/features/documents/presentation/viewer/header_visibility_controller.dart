import 'dart:async';

import 'package:flutter/foundation.dart';

class HeaderVisibilityController extends ChangeNotifier {
  static const _autoHideDelay = Duration(seconds: 6);

  bool _visible = true;
  Timer? _autoHideTimer;
  int _activeInteractions = 0;

  bool get visible => _visible;

  void scheduleAutoHide() {
    _autoHideTimer?.cancel();
    if (_activeInteractions > 0) return;
    _autoHideTimer = Timer(_autoHideDelay, () {
      _visible = false;
      notifyListeners();
    });
  }

  void cancelAutoHide() => _autoHideTimer?.cancel();

  void beginInteraction() {
    _activeInteractions++;
    cancelAutoHide();
  }

  void endInteraction() {
    if (_activeInteractions == 0) return;
    _activeInteractions--;
    if (_activeInteractions == 0 && _visible) scheduleAutoHide();
  }

  void toggle() {
    _visible = !_visible;
    notifyListeners();
    if (_visible) {
      scheduleAutoHide();
    } else {
      _autoHideTimer?.cancel();
    }
  }

  @override
  void dispose() {
    _autoHideTimer?.cancel();
    super.dispose();
  }
}
