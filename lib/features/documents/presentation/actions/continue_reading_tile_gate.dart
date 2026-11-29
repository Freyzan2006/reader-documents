import 'package:flutter/widgets.dart';

import '../../application/continue_reading_tile.dart';

class ContinueReadingTileGate extends StatefulWidget {
  const ContinueReadingTileGate({required this.builder, super.key});

  final Widget Function(BuildContext context) builder;

  @override
  State<ContinueReadingTileGate> createState() =>
      _ContinueReadingTileGateState();
}

class _ContinueReadingTileGateState extends State<ContinueReadingTileGate> {
  late final Future<bool> _canRequest = ContinueReadingTile.canRequest();

  @override
  Widget build(BuildContext context) {
    if (!ContinueReadingTile.supported) return const SizedBox.shrink();

    return FutureBuilder<bool>(
      future: _canRequest,
      builder: (context, snapshot) => snapshot.data == true
          ? widget.builder(context)
          : const SizedBox.shrink(),
    );
  }
}
