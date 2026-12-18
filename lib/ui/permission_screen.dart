import 'package:flutter/material.dart';

import 'theme.dart';

/// Shown when Bluetooth / Nearby permissions are denied.
class PermissionScreen extends StatelessWidget {
  const PermissionScreen({super.key, required this.onAllow});

  final VoidCallback onAllow;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(BlueSpace.margin),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Blue needs Bluetooth to find people nearby.',
                  style: BlueText.of(context).body,
                ),
                const SizedBox(height: BlueSpace.x3),
                FilledButton(onPressed: onAllow, child: const Text('Allow')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
