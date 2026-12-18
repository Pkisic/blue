import 'package:flutter/material.dart';

import '../theme.dart';

/// A text input on Paper with a bottom line, 12 dp corners and an error
/// line beneath it. The line turns Cobalt when focused and Fault on error.
class WideInput extends StatefulWidget {
  const WideInput({
    super.key,
    required this.controller,
    required this.hint,
    this.style,
    this.obscure = false,
    this.autofocus = false,
    this.error,
    this.onChanged,
    this.onSubmitted,
    this.textInputAction,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String hint;

  /// Defaults to the body style; pass a wide style for names.
  final TextStyle? style;
  final bool obscure;
  final bool autofocus;
  final String? error;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction? textInputAction;
  final int? maxLines;

  @override
  State<WideInput> createState() => _WideInputState();
}

class _WideInputState extends State<WideInput> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  void _onFocus() => setState(() {});

  @override
  void dispose() {
    _focus
      ..removeListener(_onFocus)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = BlueColors.of(context);
    final t = BlueText.of(context);
    final style = widget.style ?? t.body;
    final error = widget.error;
    final lineColor = error != null
        ? c.fault
        : _focus.hasFocus
            ? c.cobalt
            : c.inkMuted;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(BlueRadii.input),
          child: ColoredBox(
            color: c.paper,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ConstrainedBox(
                  constraints:
                      const BoxConstraints(minHeight: BlueSpace.target),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: BlueSpace.x2,
                      vertical: BlueSpace.x1,
                    ),
                    child: Center(
                      child: TextField(
                        controller: widget.controller,
                        focusNode: _focus,
                        autofocus: widget.autofocus,
                        obscureText: widget.obscure,
                        enableSuggestions: !widget.obscure,
                        autocorrect: false,
                        maxLines: widget.obscure ? 1 : widget.maxLines,
                        minLines: 1,
                        style: style,
                        cursorColor: c.cobalt,
                        textCapitalization: widget.obscure
                            ? TextCapitalization.none
                            : TextCapitalization.sentences,
                        textInputAction: widget.textInputAction,
                        onChanged: widget.onChanged,
                        onSubmitted: widget.onSubmitted,
                        decoration: InputDecoration.collapsed(
                          hintText: widget.hint,
                          hintStyle: style.copyWith(color: c.inkMuted),
                        ),
                      ),
                    ),
                  ),
                ),
                Container(
                  key: const Key('input-line'),
                  height: _focus.hasFocus || error != null
                      ? BlueSpace.stroke
                      : BlueSpace.hairline,
                  color: lineColor,
                ),
              ],
            ),
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(
              top: BlueSpace.x1,
              left: BlueSpace.x2,
            ),
            child: Text(
              error,
              style: t.small.copyWith(color: c.fault),
              semanticsLabel: error,
            ),
          ),
      ],
    );
  }
}
