import 'dart:async';

import 'package:flutter/material.dart';

import '../app/services.dart';
import '../core/chat_transport.dart';
import '../core/room_client.dart';
import '../core/room_host.dart';
import 'chat/chat_screen.dart';
import 'chat/room_session.dart';
import 'permission_view.dart';
import 'theme.dart';
import 'widgets/line_glyph.dart';
import 'widgets/member_dots.dart';
import 'widgets/pulse_field.dart';
import 'widgets/round_control.dart';
import 'widgets/shake.dart';

/// Home is discovery: it listens for rooms while visible, lists them, joins
/// one inline with a password, or creates one from the round +.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.services,
    required this.transport,
  });

  final AppServices services;
  final ChatTransport transport;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  bool? _permitted;
  bool _inRoom = false;
  bool _foreground = true;
  StreamSubscription<DiscoveredRoom>? _scan;
  final Map<String, DiscoveredRoom> _rooms = {};

  // Join.
  String? _expanded;
  final _joinPassword = TextEditingController();
  bool _wrongPassword = false;
  int _shakes = 0;
  bool _busy = false;

  // Create.
  bool _creating = false;
  final _roomName = TextEditingController();
  final _createPassword = TextEditingController();

  bool get _scanning => _scan != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _roomName.addListener(_refresh);
    _createPassword.addListener(_refresh);
    _checkAndScan();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopScan();
    _joinPassword.dispose();
    _roomName.dispose();
    _createPassword.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _foreground = true;
        _checkAndScan();
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        _foreground = false;
        _stopScan();
        _refresh();
      case AppLifecycleState.inactive:
        break;
    }
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  Future<void> _checkAndScan() async {
    final ok = await widget.services.permissionGate.check();
    if (!mounted) return;
    setState(() => _permitted = ok);
    _startScan();
  }

  Future<void> _allow() async {
    final ok = await widget.services.permissionGate.request();
    if (!mounted) return;
    setState(() => _permitted = ok);
    _startScan();
  }

  void _startScan() {
    if (_scan != null ||
        _permitted != true ||
        _inRoom ||
        _busy ||
        !_foreground ||
        !mounted) {
      return;
    }
    setState(() {
      _scan = widget.transport.discoverRooms().listen(
            (room) => setState(() => _rooms[room.endpointId] = room),
            onError: (Object _) => _stopScan(),
            onDone: () {
              _scan = null;
              _refresh();
            },
          );
    });
  }

  void _stopScan() {
    final scan = _scan;
    _scan = null;
    scan?.cancel();
  }

  void _toggleRoom(String endpointId) {
    setState(() {
      _expanded = _expanded == endpointId ? null : endpointId;
      _creating = false;
      _wrongPassword = false;
      _joinPassword.clear();
    });
  }

  void _toggleCreate() {
    setState(() {
      _creating = !_creating;
      _expanded = null;
    });
  }

  Future<String> _myName() async =>
      (await widget.services.nameStore.load()) ?? '';

  Future<void> _join(DiscoveredRoom room) async {
    if (_busy || _joinPassword.text.isEmpty) return;
    final name = await _myName();
    if (name.trim().isEmpty) return;
    setState(() => _busy = true);
    _stopScan();
    final client = RoomClient(widget.transport);
    final session = RoomSession.client(client);
    final result = await client.join(
      room,
      name: name,
      password: _joinPassword.text,
    );
    if (!mounted) {
      session.dispose();
      return;
    }
    if (result == JoinResult.joined) {
      setState(() {
        _busy = false;
        _expanded = null;
        _joinPassword.clear();
      });
      await _openRoom(session);
      return;
    }
    session.dispose();
    setState(() {
      _busy = false;
      _wrongPassword = true;
      _shakes++;
    });
    _startScan();
  }

  Future<void> _create() async {
    if (_busy || !_canCreate) return;
    final name = await _myName();
    if (name.trim().isEmpty) return;
    setState(() => _busy = true);
    _stopScan();
    final host = RoomHost(
      widget.transport,
      hostName: name,
      roomName: _roomName.text,
      password: _createPassword.text,
    );
    final session = RoomSession.host(host);
    await host.start();
    if (!mounted) {
      await session.leave();
      session.dispose();
      return;
    }
    setState(() {
      _busy = false;
      _creating = false;
      _roomName.clear();
      _createPassword.clear();
    });
    await _openRoom(session);
  }

  Future<void> _openRoom(RoomSession session) async {
    _stopScan();
    setState(() => _inRoom = true);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatScreen(
          session: session,
          nameStore: widget.services.nameStore,
        ),
      ),
    );
    // Leave before scanning again: closing a hosted room stops the radio.
    await session.leave();
    if (!mounted) return;
    setState(() {
      _inRoom = false;
      _rooms.clear();
    });
    _startScan();
  }

  bool get _canCreate =>
      _roomName.text.trim().isNotEmpty && _createPassword.text.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final c = blueColors(context);
    final permitted = _permitted;
    return PopScope(
      canPop: !_creating && _expanded == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          setState(() {
            _creating = false;
            _expanded = null;
          });
        }
      },
      child: Scaffold(
        body: Stack(
          children: [
            if (permitted == true)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: BlueSpace.units(36),
                child: PulseField(running: _scanning),
              ),
            if (permitted == false)
              SafeArea(child: PermissionView(onAllow: _allow)),
            if (permitted == true)
              SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(BlueSpace.margin),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _CreatePanel(
                              open: _creating,
                              roomName: _roomName,
                              password: _createPassword,
                              onConfirm: _canCreate && !_busy ? _create : null,
                            ),
                            if (_rooms.isEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: BlueSpace.grid,
                                ),
                                child: Text(
                                  'No rooms nearby yet',
                                  style: BlueType.text(
                                    BlueType.body,
                                    c.inkMuted,
                                  ),
                                ),
                              ),
                            for (final room in _rooms.values)
                              KeyedSubtree(
                                key: ValueKey(room.endpointId),
                                child: _RoomRow(
                                  room: room,
                                  open: _expanded == room.endpointId,
                                  password: _joinPassword,
                                  wrongPassword: _wrongPassword,
                                  shakes: _shakes,
                                  onTap: () => _toggleRoom(room.endpointId),
                                  onPasswordChanged: () {
                                    if (_wrongPassword) {
                                      setState(() => _wrongPassword = false);
                                    } else {
                                      _refresh();
                                    }
                                  },
                                  onJoin: _busy ? null : () => _join(room),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        BlueSpace.margin,
                        0,
                        BlueSpace.margin,
                        BlueSpace.margin,
                      ),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: RoundControl(
                          glyph: LineGlyph.plus,
                          semanticLabel: 'Create room',
                          onPressed: _toggleCreate,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A Paper input with an Ink outline (Cobalt on focus, Fault on error).
InputDecoration blueInput(
  BuildContext context, {
  required String hint,
  bool fault = false,
  TextStyle? hintStyle,
}) {
  final c = blueColors(context);
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(BlueRadii.input),
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    hintText: hint,
    hintStyle: hintStyle,
    filled: true,
    fillColor: c.paper,
    enabledBorder: border(fault ? c.fault : c.ink),
    focusedBorder: border(fault ? c.fault : c.cobalt, 2),
  );
}

class _RoomRow extends StatelessWidget {
  const _RoomRow({
    required this.room,
    required this.open,
    required this.password,
    required this.wrongPassword,
    required this.shakes,
    required this.onTap,
    required this.onPasswordChanged,
    required this.onJoin,
  });

  final DiscoveredRoom room;
  final bool open;
  final TextEditingController password;
  final bool wrongPassword;
  final int shakes;
  final VoidCallback onTap;
  final VoidCallback onPasswordChanged;
  final VoidCallback? onJoin;

  @override
  Widget build(BuildContext context) {
    final c = blueColors(context);
    return Column(
      key: ValueKey('room-row-${room.roomName}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: BlueSizes.touchTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: BlueSpace.grid),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      room.roomName,
                      style: BlueType.name(BlueType.title, c.ink),
                    ),
                  ),
                  const SizedBox(width: BlueSpace.grid * 2),
                  MemberDots(count: room.memberCount),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : BlueMotion.slide,
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: !open
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(bottom: BlueSpace.grid * 2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Shake(
                              trigger: shakes,
                              child: TextField(
                                controller: password,
                                autofocus: true,
                                obscureText: true,
                                style: BlueType.text(BlueType.body, c.ink),
                                onChanged: (_) => onPasswordChanged(),
                                onSubmitted: (_) => onJoin?.call(),
                                decoration: blueInput(
                                  context,
                                  hint: 'Password',
                                  fault: wrongPassword,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: BlueSpace.grid),
                          RoundControl(
                            glyph: LineGlyph.confirm,
                            semanticLabel: 'Join',
                            onPressed: onJoin,
                          ),
                        ],
                      ),
                      if (wrongPassword)
                        Padding(
                          padding: const EdgeInsets.only(top: BlueSpace.grid),
                          child: Text(
                            'Wrong password',
                            style: BlueType.text(BlueType.small, c.fault),
                          ),
                        ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

class _CreatePanel extends StatelessWidget {
  const _CreatePanel({
    required this.open,
    required this.roomName,
    required this.password,
    required this.onConfirm,
  });

  final bool open;
  final TextEditingController roomName;
  final TextEditingController password;
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) {
    final c = blueColors(context);
    final wide = BlueType.name(BlueType.title, c.ink);
    return AnimatedSize(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : BlueMotion.slide,
      curve: Curves.easeOut,
      alignment: Alignment.topCenter,
      child: !open
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(bottom: BlueSpace.margin),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: roomName,
                    autofocus: true,
                    style: wide,
                    textInputAction: TextInputAction.next,
                    decoration: blueInput(
                      context,
                      hint: 'Room name',
                      hintStyle: wide.copyWith(color: c.inkMuted),
                    ),
                  ),
                  const SizedBox(height: BlueSpace.grid),
                  TextField(
                    controller: password,
                    obscureText: true,
                    style: BlueType.text(BlueType.body, c.ink),
                    onSubmitted: (_) => onConfirm?.call(),
                    decoration: blueInput(context, hint: 'Password'),
                  ),
                  const SizedBox(height: BlueSpace.grid),
                  Align(
                    alignment: Alignment.centerRight,
                    child: RoundControl(
                      glyph: LineGlyph.confirm,
                      semanticLabel: 'Start room',
                      onPressed: onConfirm,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
