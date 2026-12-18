import 'package:flutter/material.dart';

import '../app/services.dart';
import '../core/chat_transport.dart';
import 'home_screen.dart';
import 'name_screen.dart';
import 'theme.dart';

/// The app: the name screen on first launch, discovery after that.
class BlueApp extends StatelessWidget {
  const BlueApp({super.key, required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Blue',
        debugShowCheckedModeBanner: false,
        theme: buildBlueTheme(Brightness.light),
        darkTheme: buildBlueTheme(Brightness.dark),
        themeMode: ThemeMode.system,
        home: _Root(services: services),
      );
}

class _Root extends StatefulWidget {
  const _Root({required this.services});

  final AppServices services;

  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  late final ChatTransport _transport = widget.services.transportFactory();
  bool _loaded = false;
  String? _name;

  @override
  void initState() {
    super.initState();
    widget.services.nameStore.load().then((name) {
      if (!mounted) return;
      setState(() {
        _loaded = true;
        _name = name;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const Scaffold();
    if (_name == null) {
      return NameScreen(
        store: widget.services.nameStore,
        onSaved: (name) => setState(() => _name = name),
      );
    }
    return HomeScreen(services: widget.services, transport: _transport);
  }
}
