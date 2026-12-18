import 'package:flutter/material.dart';

import 'theme.dart';

/// Shown when Bluetooth/Nearby permissions are denied.
class PermissionView extends StatelessWidget {
  const PermissionView({super.key, required this.onAllow});

  final VoidCallback onAllow;

  static const message = 'Blue needs Bluetooth to find people nearby.';

  @override
  Widget build(BuildContext context) {
    final c = blueColors(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(BlueSpace.margin),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, style: BlueType.text(BlueType.body, c.ink)),
            const SizedBox(height: BlueSpace.grid * 2),
            TextButton(
              onPressed: onAllow,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: BlueSpace.grid),
              ),
              child: Text(
                'Allow',
                style: BlueType.primary(BlueType.body, c.cobalt),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
