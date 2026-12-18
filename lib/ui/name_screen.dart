import 'package:flutter/material.dart';

import 'theme.dart';
import 'widgets/line_icon.dart';
import 'widgets/round_button.dart';
import 'widgets/wide_input.dart';

/// First launch: one wide name input; the round confirm appears once a name
/// exists.
class NameScreen extends StatefulWidget {
  const NameScreen({super.key, required this.onConfirmed});

  final ValueChanged<String> onConfirmed;

  @override
  State<NameScreen> createState() => _NameScreenState();
}

class _NameScreenState extends State<NameScreen> {
  final _name = TextEditingController();

  bool get _hasName => _name.text.trim().isNotEmpty;

  void _confirm() {
    if (_hasName) widget.onConfirmed(_name.text.trim());
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(BlueSpace.margin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: WideInput(
                      key: const Key('name-input'),
                      controller: _name,
                      hint: 'Your name',
                      style: BlueText.of(context).wideDisplay,
                      autofocus: true,
                      textInputAction: TextInputAction.done,
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _confirm(),
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: BlueSpace.target,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _hasName
                      ? RoundButton(
                          key: const Key('name-confirm'),
                          icon: LineIconKind.check,
                          label: 'Continue',
                          onPressed: _confirm,
                        )
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
