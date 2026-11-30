import 'package:flutter/widgets.dart';

import '../../application/continue_reading_tile.dart';

enum ContinueReadingTileAvailability { unavailable, manual, request }

class ContinueReadingTileGate extends StatefulWidget {
  const ContinueReadingTileGate({required this.builder, super.key});

  final Widget Function(
    BuildContext context,
    ContinueReadingTileAvailability availability,
  )
  builder;

  @override
  State<ContinueReadingTileGate> createState() =>
      _ContinueReadingTileGateState();
}

class _ContinueReadingTileGateState extends State<ContinueReadingTileGate> {
  late final Future<ContinueReadingTileAvailability> _availability = _resolve();

  Future<ContinueReadingTileAvailability> _resolve() async {
    if (!ContinueReadingTile.supported) {
      return ContinueReadingTileAvailability.unavailable;
    }
    return await ContinueReadingTile.canRequest()
        ? ContinueReadingTileAvailability.request
        : ContinueReadingTileAvailability.manual;
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<ContinueReadingTileAvailability>(
        future: _availability,
        builder: (context, snapshot) {
          final availability = snapshot.data;
          if (availability == null ||
              availability == ContinueReadingTileAvailability.unavailable) {
            return const SizedBox.shrink();
          }
          return widget.builder(context, availability);
        },
      );
}
