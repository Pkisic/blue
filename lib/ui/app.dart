import 'package:flutter/material.dart';

import '../core/chat_transport.dart';
import '../platform/name_store.dart';
import '../platform/permission_gate.dart';
import 'home_screen.dart';
import 'name_screen.dart';
import 'permission_screen.dart';
import 'theme.dart';

/// The Blue app: name on first launch, then the permission gate, then home.
class BlueApp extends StatelessWidget {
  const BlueApp({
    super.key,
    required this.transport,
    required this.nameStore,
    required this.permissions,
  });

  final ChatTransport transport;
  final NameStore nameStore;
  final PermissionGate permissions;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Blue',
      debugShowCheckedModeBanner: false,
      theme: blueLight(),
      darkTheme: blueDark(),
      themeMode: ThemeMode.system,
      home: _Root(
        transport: transport,
        nameStore: nameStore,
        permissions: permissions,
      ),
    );
  }
}

enum _Phase { loading, name, permission, home }

class _Root extends StatefulWidget {
  const _Root({
    required this.transport,
    required this.nameStore,
    required this.permissions,
  });

  final ChatTransport transport;
  final NameStore nameStore;
  final PermissionGate permissions;

  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  _Phase _phase = _Phase.loading;
  String _name = '';

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final name = await widget.nameStore.load();
    if (!mounted) return;
    if (name == null || name.trim().isEmpty) {
      setState(() => _phase = _Phase.name);
      return;
    }
    _name = name.trim();
    await _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    final granted = await widget.permissions.isGranted();
    if (!mounted) return;
    setState(() => _phase = granted ? _Phase.home : _Phase.permission);
  }

  Future<void> _onName(String name) async {
    await widget.nameStore.save(name);
    _name = name;
    await _checkPermissions();
  }

  Future<void> _onAllow() async {
    final granted = await widget.permissions.request();
    if (!mounted || !granted) return;
    setState(() => _phase = _Phase.home);
  }

  @override
  Widget build(BuildContext context) {
    return switch (_phase) {
      _Phase.loading => const Scaffold(),
      _Phase.name => NameScreen(onConfirmed: _onName),
      _Phase.permission => PermissionScreen(onAllow: _onAllow),
      _Phase.home => HomeScreen(
          transport: widget.transport,
          nameStore: widget.nameStore,
          name: _name,
        ),
    };
  }
}
