/// A line in the room: either text from a member or a system notice.
class ChatMessage {
  const ChatMessage.text(String this.sender, this.text) : isSystem = false;

  const ChatMessage.system(this.text)
      : sender = null,
        isSystem = true;

  /// Name of the member who wrote it; null for system messages.
  final String? sender;
  final String text;
  final bool isSystem;

  @override
  bool operator ==(Object other) =>
      other is ChatMessage &&
      other.sender == sender &&
      other.text == text &&
      other.isSystem == isSystem;

  @override
  int get hashCode => Object.hash(sender, text, isSystem);

  @override
  String toString() =>
      isSystem ? 'ChatMessage.system($text)' : 'ChatMessage($sender: $text)';
}
