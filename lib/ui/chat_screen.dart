import 'package:flutter/material.dart';

import '../core/chat_message.dart';
import '../platform/name_store.dart';
import 'chat_session.dart';
import 'theme.dart';
import 'widgets/bubble.dart';
import 'widgets/line_icon.dart';
import 'widgets/member_dots.dart';
import 'widgets/round_button.dart';
import 'widgets/signal_line.dart';
import 'widgets/wide_input.dart';

/// A room: wide name and member dots, the signal line, messages, input.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.session, required this.nameStore});

  final ChatSession session;
  final NameStore nameStore;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _message = TextEditingController();
  final _rename = TextEditingController();
  bool _renaming = false;
  bool _leaving = false;

  ChatSession get _session => widget.session;

  @override
  void dispose() {
    _session.dispose();
    _message.dispose();
    _rename.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _message.text;
    if (!_session.canSend(text)) return;
    _message.clear();
    await _session.send(text.trim());
  }

  Future<void> _leave() async {
    if (_leaving) return;
    _leaving = true;
    await _session.leave();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _startRename() async {
    final saved = await widget.nameStore.load();
    if (!mounted) return;
    _rename.text = saved ?? _session.selfName;
    setState(() => _renaming = true);
  }

  Future<void> _saveName() async {
    final name = _rename.text.trim();
    if (name.isEmpty) return;
    await widget.nameStore.save(name);
    if (mounted) setState(() => _renaming = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = BlueText.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        key: const Key('chat-screen'),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: Listenable.merge([
              _session.messages,
              _session.members,
              _session.connected,
              _message,
            ]),
            builder: (context, _) {
              final connected = _session.connected.value;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(context).height * 0.4,
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              BlueSpace.margin,
                              BlueSpace.x1,
                              BlueSpace.x1,
                              BlueSpace.x1,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(_session.roomName,
                                      style: t.wideTitle),
                                ),
                                const SizedBox(width: BlueSpace.x1),
                                MemberDots(
                                  count: _session.members.value.length,
                                  includesMe: true,
                                  onLongPressMe: _startRename,
                                ),
                                RoundButton(
                                  key: const Key('leave'),
                                  icon: LineIconKind.leave,
                                  label: 'Leave room',
                                  filled: false,
                                  onPressed: _leave,
                                ),
                              ],
                            ),
                          ),
                          if (_renaming) _renameRow(),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: BlueSpace.margin,
                            ),
                            child: SignalLine(connected: connected),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(child: _messages(_session.messages.value)),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      BlueSpace.margin,
                      BlueSpace.x1,
                      BlueSpace.margin,
                      BlueSpace.x2,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxHeight: MediaQuery.sizeOf(context).height / 4,
                            ),
                            child: SingleChildScrollView(
                              reverse: true,
                              child: WideInput(
                                key: const Key('message-input'),
                                controller: _message,
                                hint: 'Message',
                                maxLines: null,
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => _send(),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: BlueSpace.x1),
                        RoundButton(
                          key: const Key('send'),
                          icon: LineIconKind.send,
                          label: 'Send',
                          onPressed:
                              _session.canSend(_message.text) ? _send : null,
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _renameRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        BlueSpace.margin,
        0,
        BlueSpace.margin,
        BlueSpace.x2,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: WideInput(
              key: const Key('rename-input'),
              controller: _rename,
              hint: 'Your name',
              style: BlueText.of(context).wideBody,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _saveName(),
            ),
          ),
          const SizedBox(width: BlueSpace.x1),
          RoundButton(
            key: const Key('rename-confirm'),
            icon: LineIconKind.check,
            label: 'Save name',
            onPressed: _rename.text.trim().isEmpty ? null : _saveName,
          ),
        ],
      ),
    );
  }

  Widget _messages(List<ChatMessage> messages) {
    final t = BlueText.of(context);
    final maxBubble = MediaQuery.sizeOf(context).width * 0.8;
    // Show a sender's name only when it differs from the previous text.
    final showName = List<bool>.filled(messages.length, false);
    String? previous;
    for (var i = 0; i < messages.length; i++) {
      final m = messages[i];
      if (m.isSystem) continue;
      final mine = m.sender == _session.selfName;
      showName[i] = !mine && m.sender != previous;
      previous = m.sender;
    }
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.symmetric(
        horizontal: BlueSpace.margin,
        vertical: BlueSpace.x2,
      ),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final i = messages.length - 1 - index;
        final m = messages[i];
        if (m.isSystem) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: BlueSpace.x1),
            child: Text(m.text, style: t.muted),
          );
        }
        final mine = m.sender == _session.selfName;
        return Padding(
          key: ObjectKey(m),
          padding: EdgeInsets.only(
            top: showName[i] ? BlueSpace.x2 : BlueSpace.half,
            bottom: BlueSpace.half,
          ),
          child: Column(
            crossAxisAlignment:
                mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              if (showName[i])
                Padding(
                  padding: const EdgeInsets.only(
                    left: BlueSpace.x1,
                    bottom: BlueSpace.half,
                  ),
                  child: Text(m.sender!, style: t.wideBody),
                ),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxBubble),
                child: Bubble(text: m.text, mine: mine),
              ),
            ],
          ),
        );
      },
    );
  }
}
