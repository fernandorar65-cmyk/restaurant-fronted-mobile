import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Campo cuyo valor vive fuera (en un controller de pantalla): refleja [text] cuando cambia
/// desde allí y conserva el cursor mientras se escribe.
class DraftTextField extends StatefulWidget {
  const DraftTextField({
    super.key,
    required this.text,
    required this.onChanged,
    this.decoration = const InputDecoration(),
    this.style,
    this.keyboardType,
    this.inputFormatters,
  });

  final String text;
  final ValueChanged<String> onChanged;
  final InputDecoration decoration;
  final TextStyle? style;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;

  @override
  State<DraftTextField> createState() => _DraftTextFieldState();
}

class _DraftTextFieldState extends State<DraftTextField> {
  late final TextEditingController _controller = TextEditingController(text: widget.text);

  @override
  void didUpdateWidget(covariant DraftTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.text != _controller.text) {
      _controller.value = TextEditingValue(text: widget.text, selection: TextSelection.collapsed(offset: widget.text.length));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
        controller: _controller,
        onChanged: widget.onChanged,
        decoration: widget.decoration,
        style: widget.style,
        keyboardType: widget.keyboardType,
        inputFormatters: widget.inputFormatters,
      );
}
