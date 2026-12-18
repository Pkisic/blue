import 'package:flutter/material.dart';

import '../app/name_store.dart';
import 'theme.dart';
import 'widgets/line_glyph.dart';
import 'widgets/round_control.dart';

/// First launch: one wide name input, and a round confirm once a name exists.
class NameScreen extends StatefulWidget {
  const NameScreen({super.key, required this.store, required this.onSaved});

  final NameStore store;
  final ValueChanged<String> onSaved;

  @override
  State<NameScreen> createState() => _NameScreenState();
}

class _NameScreenState extends State<NameScreen> {
  final _controller = TextEditingController();

  String get _name => _controller.text.trim();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final name = _name;
    if (name.isEmpty) return;
    await widget.store.save(name);
    widget.onSaved(name);
  }

  @override
  Widget build(BuildContext context) {
    final c = blueColors(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(BlueSpace.margin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Center(
                  child: NameField(
                    controller: _controller,
                    style: BlueType.name(BlueType.display, c.ink),
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _confirm(),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: _name.isEmpty
                    ? const SizedBox.square(dimension: BlueSizes.touchTarget)
                    : RoundControl(
                        glyph: LineGlyph.confirm,
                        semanticLabel: 'Continue',
                        onPressed: _confirm,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The wide "Your name" input with an underline in Ink (Cobalt on focus).
class NameField extends StatelessWidget {
  const NameField({
    super.key,
    required this.controller,
    required this.style,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = true,
  });

  final TextEditingController controller;
  final TextStyle style;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final c = blueColors(context);
    return TextField(
      controller: controller,
      autofocus: autofocus,
      style: style,
      textCapitalization: TextCapitalization.words,
      textInputAction: TextInputAction.done,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      decoration: InputDecoration(
        hintText: 'Your name',
        hintStyle: style.copyWith(color: c.inkMuted),
        filled: false,
        contentPadding: const EdgeInsets.symmetric(vertical: BlueSpace.grid),
        enabledBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: c.ink),
        ),
        focusedBorder: UnderlineInputBorder(
          borderSide: BorderSide(color: c.cobalt, width: 2),
        ),
      ),
    );
  }
}
