import 'package:flutter/material.dart';

import '../../core/phone.dart';
import '../theme.dart';

/// +880 mobile input. Reports E.164, or null while invalid.
class PhoneField extends StatefulWidget {
  const PhoneField({
    super.key,
    required this.onChanged,
    this.initial,
    this.label,
    this.onText,
  });

  final String? label;

  /// Raw text, so a form can tell "left empty" from "typed wrong".
  final ValueChanged<String>? onText;

  final ValueChanged<String?> onChanged;

  /// E.164 number to prefill.
  final String? initial;

  @override
  State<PhoneField> createState() => _PhoneFieldState();
}

class _PhoneFieldState extends State<PhoneField> {
  late final _controller = TextEditingController(
      text: widget.initial == null ? '' : displayPhone(widget.initial!));
  bool _showError = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      // Validate on blur, never per keystroke.
      onFocusChange: (focused) => setState(() => _showError = !focused &&
          _controller.text.isNotEmpty &&
          normalizePhone(_controller.text) == null),
      child: TextField(
        controller: _controller,
        keyboardType: TextInputType.phone,
        onChanged: (v) {
          widget.onText?.call(v);
          widget.onChanged(normalizePhone(v));
          if (_showError && normalizePhone(v) != null) {
            setState(() => _showError = false);
          }
        },
        decoration: InputDecoration(
          labelText: widget.label ?? context.l10n.phoneLabel,
          hintText: '01XXX-XXXXXX',
          errorText: _showError ? context.l10n.phoneInvalid : null,
        ),
      ),
    );
  }
}
