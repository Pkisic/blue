import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../core/chat_transport.dart';
import '../core/room_client.dart';
import '../core/room_host.dart';
import '../platform/name_store.dart';
import 'chat_screen.dart';
import 'chat_session.dart';
import 'theme.dart';
import 'widgets/line_icon.dart';
import 'widgets/member_dots.dart';
import 'widgets/pulse.dart';
import 'widgets/round_button.dart';
import 'widgets/wide_input.dart';

/// Home is discovery: it listens while visible and lists nearby rooms.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.transport,
    required this.nameStore,
    required this.name,
  });

  final ChatTransport transport;
  final NameStore nameStore;

  /// The saved user name at the time home opened.
  final String name;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final Map<String, DiscoveredRoom> _rooms = {};
  StreamSubscription<DiscoveredRoom>? _scan;

  String? _open;
  final _joinPassword = TextEditingController();
  bool _wrongPassword = false;
  bool _busy = false;
  late final AnimationController _shake;

  bool _creating = false;
  final _roomName = TextEditingController();
  final _roomPassword = TextEditingController();

  bool get _scanning => _scan != null;

  @override
  void initState() {
    super.initState();
    _shake = AnimationController(vsync: this, duration: BlueMotion.shake);
    _startScan();
  }

  @override
  void dispose() {
    _stopScan();
    _shake.dispose();
    _joinPassword.dispose();
    _roomName.dispose();
    _roomPassword.dispose();
    super.dispose();
  }

  void _startScan() {
    if (_scan != null) return;
    _rooms.clear();
    _scan = widget.transport.discoverRooms().listen(
      (room) {
        if (mounted) setState(() => _rooms[room.endpointId] = room);
      },
      onError: (Object _) {},
    );
  }

  void _stopScan() {
    _scan?.cancel();
    _scan = null;
  }

  Future<String> _name() async {
    final saved = await widget.nameStore.load();
    return saved == null || saved.trim().isEmpty ? widget.name : saved.trim();
  }

  void _toggleRoom(String id) {
    setState(() {
      _creating = false;
      _wrongPassword = false;
      _joinPassword.clear();
      _open = _open == id ? null : id;
    });
  }

  void _toggleCreate() {
    setState(() {
      _open = null;
      _creating = !_creating;
    });
  }

  Future<void> _join(DiscoveredRoom room) async {
    final password = _joinPassword.text;
    if (_busy || password.isEmpty) return;
    setState(() => _busy = true);
    final attempt = await ChatSession.join(
      widget.transport,
      room,
      name: await _name(),
      password: password,
    );
    if (!mounted) {
      attempt.session?.dispose();
      return;
    }
    setState(() => _busy = false);
    final session = attempt.session;
    if (session != null) {
      await _openChat(session);
      return;
    }
    setState(() => _wrongPassword = attempt.result == JoinResult.wrongPassword);
    _shake.forward(from: 0);
  }

  Future<void> _create() async {
    final roomName = _roomName.text.trim();
    final password = _roomPassword.text;
    if (_busy || roomName.isEmpty || password.isEmpty) return;
    setState(() => _busy = true);
    final host = RoomHost(
      widget.transport,
      hostName: await _name(),
      roomName: roomName,
      password: password,
    );
    final session = ChatSession.host(host);
    try {
      await host.start();
    } on Object {
      session.dispose();
      if (mounted) setState(() => _busy = false);
      return;
    }
    if (!mounted) {
      session.dispose();
      return;
    }
    setState(() => _busy = false);
    await _openChat(session);
  }

  Future<void> _openChat(ChatSession session) async {
    setState(_stopScan);
    await Navigator.of(context).push(PageRouteBuilder<void>(
      transitionDuration: BlueMotion.slide,
      reverseTransitionDuration: BlueMotion.slide,
      pageBuilder: (_, __, ___) =>
          ChatScreen(session: session, nameStore: widget.nameStore),
      transitionsBuilder: (_, animation, __, child) =>
          FadeTransition(opacity: animation, child: child),
    ));
    if (!mounted) return;
    setState(() {
      _open = null;
      _creating = false;
      _wrongPassword = false;
      _joinPassword.clear();
      _roomName.clear();
      _roomPassword.clear();
      _startScan();
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = BlueText.of(context);
    return PopScope(
      canPop: !_creating && _open == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          setState(() {
            _creating = false;
            _open = null;
          });
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Stack(
            children: [
              if (_scanning)
                const Positioned.fill(child: IgnorePointer(child: Pulse())),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(BlueSpace.margin),
                      children: [
                        AnimatedSize(
                          duration: BlueMotion.slide,
                          curve: Curves.easeOut,
                          alignment: Alignment.topCenter,
                          child: _creating
                              ? _createForm()
                              : const SizedBox(width: double.infinity),
                        ),
                        for (final room in _rooms.values) _roomRow(room),
                        if (_rooms.isEmpty && !_creating)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: BlueSpace.x2,
                            ),
                            child: Text('No rooms nearby yet', style: t.body),
                          ),
                      ],
                    ),
                  ),
                  if (!_creating)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        BlueSpace.margin,
                        0,
                        BlueSpace.margin,
                        BlueSpace.margin,
                      ),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: RoundButton(
                          key: const Key('create-room'),
                          icon: LineIconKind.plus,
                          label: 'Create room',
                          onPressed: _toggleCreate,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _roomRow(DiscoveredRoom room) {
    final t = BlueText.of(context);
    final open = _open == room.endpointId;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          key: Key('room-${room.endpointId}'),
          onTap: () => _toggleRoom(room.endpointId),
          borderRadius: BorderRadius.circular(BlueRadii.input),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: BlueSpace.target),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: BlueSpace.x1),
              child: Row(
                children: [
                  Expanded(child: Text(room.roomName, style: t.wideTitle)),
                  const SizedBox(width: BlueSpace.x2),
                  Flexible(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: MemberDots(count: room.memberCount),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: BlueMotion.slide,
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child:
              open ? _joinForm(room) : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  Widget _joinForm(DiscoveredRoom room) {
    return Padding(
      padding: const EdgeInsets.only(bottom: BlueSpace.x2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: AnimatedBuilder(
              animation: _shake,
              builder: (context, child) => Transform.translate(
                key: const Key('shake'),
                offset: Offset(
                  _shake.isAnimating
                      ? sin(_shake.value * 2 * pi) * BlueSpace.x1
                      : 0,
                  0,
                ),
                child: child,
              ),
              child: WideInput(
                key: const Key('join-password'),
                controller: _joinPassword,
                hint: 'Password',
                obscure: true,
                autofocus: true,
                error: _wrongPassword ? 'Wrong password' : null,
                textInputAction: TextInputAction.go,
                onChanged: (_) {
                  if (_wrongPassword) setState(() => _wrongPassword = false);
                },
                onSubmitted: (_) => _join(room),
              ),
            ),
          ),
          const SizedBox(width: BlueSpace.x1),
          RoundButton(
            key: const Key('join-confirm'),
            icon: LineIconKind.send,
            label: 'Join',
            onPressed: _busy ? null : () => _join(room),
          ),
        ],
      ),
    );
  }

  Widget _createForm() {
    final ready = _roomName.text.trim().isNotEmpty &&
        _roomPassword.text.isNotEmpty &&
        !_busy;
    return Padding(
      padding: const EdgeInsets.only(bottom: BlueSpace.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WideInput(
            key: const Key('create-name'),
            controller: _roomName,
            hint: 'Room name',
            style: BlueText.of(context).wideTitle,
            autofocus: true,
            textInputAction: TextInputAction.next,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: BlueSpace.x2),
          WideInput(
            key: const Key('create-password'),
            controller: _roomPassword,
            hint: 'Password',
            obscure: true,
            textInputAction: TextInputAction.done,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _create(),
          ),
          const SizedBox(height: BlueSpace.x2),
          Align(
            alignment: Alignment.centerRight,
            child: RoundButton(
              key: const Key('create-confirm'),
              icon: LineIconKind.check,
              label: 'Open room',
              onPressed: ready ? _create : null,
            ),
          ),
        ],
      ),
    );
  }
}
