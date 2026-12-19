import 'package:flutter/foundation.dart';

class DocumentPageTrail extends ChangeNotifier {
  DocumentPageTrail({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  static const _burst = Duration(milliseconds: 1500);

  final DateTime Function() _clock;
  int? _returnPage;
  int? _returnBeforeBurst;
  int? _burstOrigin;
  int? _landing;
  int? _lastTarget;
  DateTime? _lastJumpAt;

  int? get returnPage => _returnPage;

  void recordJump({required int? from, required int to}) {
    if (from == null || from == to) return;
    final continuing = _isContinuing(from);
    if (!continuing) {
      _burstOrigin = from;
      _returnBeforeBurst = _returnPage;
    }
    _lastJumpAt = _clock();
    _lastTarget = to;
    _landing = to;
    final origin = _burstOrigin ?? from;
    _setReturn(_isNear(origin, to) ? _returnBeforeBurst : origin);
  }

  int? swapReturn(int? from) {
    final target = _returnPage;
    if (target == null) return null;
    _lastJumpAt = null;
    _burstOrigin = null;
    _returnBeforeBurst = null;
    _lastTarget = target;
    _landing = target;
    _setReturn(from != null && !_isNear(from, target) ? from : null);
    return target;
  }

  void onPageChanged(int? page) {
    if (page == null) return;
    final landing = _landing;
    if (landing != null) {
      if (!_isNear(page, landing)) return;
      _landing = null;
    }
    final origin = _returnPage;
    if (origin != null && _isNear(page, origin)) _setReturn(null);
  }

  void dismiss() => _setReturn(null);

  bool _isContinuing(int from) {
    final lastJumpAt = _lastJumpAt;
    final lastTarget = _lastTarget;
    final recent =
        lastJumpAt != null && _clock().difference(lastJumpAt) < _burst;
    return recent || (lastTarget != null && _isNear(from, lastTarget));
  }

  bool _isNear(int a, int b) => (a - b).abs() <= 1;

  void _setReturn(int? page) {
    if (_returnPage == page) return;
    _returnPage = page;
    notifyListeners();
  }
}
