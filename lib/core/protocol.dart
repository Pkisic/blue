import 'dart:convert';
import 'dart:typed_data';

/// Wire frames exchanged between a room host and its joiners.
///
/// Each frame is a JSON object with a `type` field, sent as UTF-8 bytes.
sealed class Frame {
  const Frame();

  String get type;

  Map<String, Object?> toFields() => const {};

  Uint8List encode() => utf8.encode(jsonEncode({'type': type, ...toFields()}));

  /// Decodes [bytes], returning null for anything malformed or unknown.
  static Frame? decode(Uint8List bytes) {
    try {
      final json = jsonDecode(utf8.decode(bytes));
      if (json is! Map<String, dynamic>) return null;
      return switch (json['type']) {
        'joinRequest' => JoinRequestFrame(json['name'] as String),
        'challenge' => ChallengeFrame(base64.decode(json['nonce'] as String)),
        'proof' => ProofFrame(base64.decode(json['mac'] as String)),
        'accepted' => AcceptedFrame(json['hostName'] as String),
        'rejected' => RejectedFrame(json['reason'] as String),
        'chat' => ChatFrame(
            sender: json['sender'] as String,
            text: json['text'] as String,
          ),
        'system' => SystemFrame(json['text'] as String),
        'leave' => const LeaveFrame(),
        'members' => MembersFrame(
            (json['names'] as List<dynamic>).cast<String>().toList(),
          ),
        _ => null,
      };
    } on Object {
      return null;
    }
  }
}

/// Joiner → host: "I want to join as [name]".
class JoinRequestFrame extends Frame {
  const JoinRequestFrame(this.name);

  final String name;

  @override
  String get type => 'joinRequest';

  @override
  Map<String, Object?> toFields() => {'name': name};
}

/// Host → joiner: a fresh random nonce to prove the password against.
class ChallengeFrame extends Frame {
  const ChallengeFrame(this.nonce);

  final Uint8List nonce;

  @override
  String get type => 'challenge';

  @override
  Map<String, Object?> toFields() => {'nonce': base64.encode(nonce)};
}

/// Joiner → host: HMAC proof of the password for the last challenge.
class ProofFrame extends Frame {
  const ProofFrame(this.mac);

  final Uint8List mac;

  @override
  String get type => 'proof';

  @override
  Map<String, Object?> toFields() => {'mac': base64.encode(mac)};
}

/// Host → joiner: the joiner is now a member.
class AcceptedFrame extends Frame {
  const AcceptedFrame(this.hostName);

  final String hostName;

  @override
  String get type => 'accepted';

  @override
  Map<String, Object?> toFields() => {'hostName': hostName};
}

/// Host → joiner: the join was refused.
class RejectedFrame extends Frame {
  const RejectedFrame(this.reason);

  static const wrongPassword = 'wrong_password';
  static const invalidName = 'invalid_name';

  final String reason;

  @override
  String get type => 'rejected';

  @override
  Map<String, Object?> toFields() => {'reason': reason};
}

/// A text message. From a joiner the sender is ignored by the host.
class ChatFrame extends Frame {
  const ChatFrame({required this.sender, required this.text});

  final String sender;
  final String text;

  @override
  String get type => 'chat';

  @override
  Map<String, Object?> toFields() => {'sender': sender, 'text': text};
}

/// Host → members: a notice such as "Ana joined".
class SystemFrame extends Frame {
  const SystemFrame(this.text);

  final String text;

  @override
  String get type => 'system';

  @override
  Map<String, Object?> toFields() => {'text': text};
}

/// Joiner → host: the member is leaving the room.
class LeaveFrame extends Frame {
  const LeaveFrame();

  @override
  String get type => 'leave';
}

/// Host → members: everyone in the room, host first, in join order.
class MembersFrame extends Frame {
  const MembersFrame(this.names);

  final List<String> names;

  @override
  String get type => 'members';

  @override
  Map<String, Object?> toFields() => {'names': names};
}
