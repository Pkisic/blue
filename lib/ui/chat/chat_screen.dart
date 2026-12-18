import 'package:flutter/material.dart';

import '../../app/name_store.dart';
import '../../core/chat_message.dart';
import '../home_screen.dart' show blueInput;
import '../name_screen.dart' show NameField;
import '../theme.dart';
import '../widgets/line_glyph.dart';
import '../widgets/member_dots.dart';
import '../widgets/round_control.dart';
import '../widgets/signal_line.dart';
import 'room_session.dart';

/// A room: wide name and member dots, the signal line, messages, composer.
/// It owns [session] and disposes it when closed.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.session, required this.nameStore});

  final RoomSession session;
  final NameStore nameStore;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _draft = TextEditingController();
  final _nameDraft = TextEditingController();
  bool _editingName = false;
  late final int _initialCount = widget.session.messages.length;

  RoomSession get _session => widget.session;

  @override
  void initState() {
    super.initState();
    _draft.addListener(_refresh);
    _nameDraft.addListener(_refresh);
  }

  @override
  void dispose() {
    _draft.dispose();
    _nameDraft.dispose();
    _session.leave();
    _session.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  bool get _canSend => _session.connected && _draft.text.trim().isNotEmpty;

  Future<void> _send() async {
    if (!_canSend) return;
    final text = _draft.text.trim();
    _draft.clear();
    await _session.send(text);
  }

  Future<void> _leave() async {
    await _session.leave();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _editName() async {
    _nameDraft.text = (await widget.nameStore.load()) ?? _session.myName;
    if (mounted) setState(() => _editingName = true);
  }

  Future<void> _saveName() async {
    final name = _nameDraft.text.trim();
    if (name.isEmpty) return;
    await widget.nameStore.save(name);
    if (mounted) setState(() => _editingName = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = blueColors(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_editingName) {
          setState(() => _editingName = false);
        } else {
          _leave();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: ListenableBuilder(
            listenable: _session,
            builder: (context, _) {
              final connected = _session.connected;
              final messages = _session.messages;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      BlueSpace.margin,
                      BlueSpace.grid,
                      BlueSpace.grid,
                      BlueSpace.grid,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _session.roomName,
                            style: BlueType.name(BlueType.title, c.ink),
                          ),
                        ),
                        MemberDots(
                          count: _session.members.length,
                          includesMe: true,
                          onLongPressMe: _editName,
                        ),
                        RoundControl(
                          glyph: LineGlyph.leave,
                          semanticLabel: 'Leave room',
                          primary: false,
                          onPressed: _leave,
                        ),
                      ],
                    ),
                  ),
                  if (_editingName) _nameEditor(c),
                  SignalLine(connected: connected),
                  if (!connected)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        BlueSpace.margin,
                        BlueSpace.grid,
                        BlueSpace.margin,
                        0,
                      ),
                      child: Text(
                        'Reconnecting',
                        style: BlueType.text(BlueType.small, c.fault),
                      ),
                    ),
                  Expanded(
                    child: ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.symmetric(
                        horizontal: BlueSpace.margin,
                        vertical: BlueSpace.grid * 2,
                      ),
                      itemCount: messages.length,
                      itemBuilder: (context, i) {
                        final index = messages.length - 1 - i;
                        final message = messages[index];
                        final previous =
                            index == 0 ? null : messages[index - 1];
                        return _Rise(
                          key: ValueKey(index),
                          animate: index >= _initialCount,
                          child: _MessageLine(
                            message: message,
                            mine: !message.isSystem &&
                                message.sender == _session.myName,
                            showSender: !message.isSystem &&
                                (previous == null ||
                                    previous.isSystem ||
                                    previous.sender != message.sender),
                          ),
                        );
                      },
                    ),
                  ),
                  _composer(c, connected),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _nameEditor(BlueColors c) => Padding(
        padding: const EdgeInsets.fromLTRB(
          BlueSpace.margin,
          0,
          BlueSpace.margin,
          BlueSpace.grid * 2,
        ),
        child: Row(
          children: [
            Expanded(
              child: NameField(
                controller: _nameDraft,
                style: BlueType.name(BlueType.body, c.ink),
                onSubmitted: (_) => _saveName(),
              ),
            ),
            const SizedBox(width: BlueSpace.grid),
            RoundControl(
              glyph: LineGlyph.confirm,
              semanticLabel: 'Save name',
              onPressed: _nameDraft.text.trim().isEmpty ? null : _saveName,
            ),
          ],
        ),
      );

  Widget _composer(BlueColors c, bool connected) => Padding(
        padding: const EdgeInsets.fromLTRB(
          BlueSpace.margin,
          0,
          BlueSpace.margin,
          BlueSpace.grid * 2,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _draft,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                style: BlueType.message(c.ink),
                onSubmitted: (_) => _send(),
                decoration: blueInput(context, hint: 'Message'),
              ),
            ),
            const SizedBox(width: BlueSpace.grid),
            RoundControl(
              glyph: LineGlyph.send,
              semanticLabel: 'Send',
              onPressed: _canSend ? _send : null,
            ),
          ],
        ),
      );
}

class _MessageLine extends StatelessWidget {
  const _MessageLine({
    required this.message,
    required this.mine,
    required this.showSender,
  });

  final ChatMessage message;
  final bool mine;
  final bool showSender;

  @override
  Widget build(BuildContext context) {
    final c = blueColors(context);
    if (message.isSystem) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: BlueSpace.grid),
        child: Text(
          message.text,
          style: BlueType.text(BlueType.small, c.inkMuted),
        ),
      );
    }
    const round = Radius.circular(BlueRadii.bubble);
    const tail = Radius.circular(BlueRadii.bubbleTail);
    final bubble = DecoratedBox(
      decoration: BoxDecoration(
        color: mine ? c.cobalt : c.haze,
        borderRadius: BorderRadius.only(
          topLeft: round,
          topRight: round,
          bottomLeft: mine ? round : tail,
          bottomRight: mine ? tail : round,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: BlueSpace.grid * 2,
          vertical: BlueSpace.grid,
        ),
        child: Text(
          message.text,
          style: BlueType.message(mine ? c.onCobalt : c.ink),
        ),
      ),
    );
    return Padding(
      padding: EdgeInsets.only(
        top: showSender ? BlueSpace.grid * 2 : BlueSpace.grid / 2,
      ),
      child: Column(
        crossAxisAlignment:
            mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (showSender && !mine)
            Padding(
              padding: const EdgeInsets.only(bottom: BlueSpace.grid / 2),
              child: Text(
                message.sender!,
                style: BlueType.name(BlueType.small, c.ink),
              ),
            ),
          FractionallySizedBox(
            widthFactor: 0.8,
            alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
            child: Align(
              alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
              child: bubble,
            ),
          ),
        ],
      ),
    );
  }
}

/// A new message rises into place (160 ms) unless motion is reduced.
class _Rise extends StatefulWidget {
  const _Rise({super.key, required this.animate, required this.child});

  final bool animate;
  final Widget child;

  @override
  State<_Rise> createState() => _RiseState();
}

class _RiseState extends State<_Rise> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: BlueMotion.rise, value: 1);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.animate &&
        _controller.value == 1 &&
        !_started &&
        !MediaQuery.disableAnimationsOf(context)) {
      _controller.forward(from: 0);
    }
    _started = true;
  }

  bool _started = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.3), end: Offset.zero)
            .animate(curved),
        child: widget.child,
      ),
    );
  }
}
