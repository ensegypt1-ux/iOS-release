import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../shared/widgets/app_text_field.dart';
import 'design_color_picker_dialog.dart';
import 'design_color_utils.dart';

class DesignHexColorField extends StatefulWidget {
  const DesignHexColorField({
    super.key,
    required this.label,
    required this.controller,
    required this.invalidMessage,
    this.readOnly = false,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final String invalidMessage;
  final bool readOnly;
  final ValueChanged<String>? onChanged;

  @override
  State<DesignHexColorField> createState() => _DesignHexColorFieldState();
}

class _DesignHexColorFieldState extends State<DesignHexColorField> {
  final _fieldKey = GlobalKey<FormFieldState<String>>();

  Future<void> _openPicker() async {
    if (widget.readOnly) return;
    final current = parseHexColor(widget.controller.text) ??
        parseHexColor(formatStoredColorToHex(widget.controller.text));
    if (current == null) return;

    final picked = await showDesignColorPickerDialog(
      context,
      initialColor: current,
    );
    if (picked == null || !mounted) return;

    final hex = formatStoredColorToHex(
      '#${picked.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}',
    );
    widget.controller.value = TextEditingValue(
      text: hex,
      selection: TextSelection.collapsed(offset: hex.length),
    );
    widget.onChanged?.call(hex);
    _fieldKey.currentState?.validate();
    setState(() {});
  }

  void _handleChanged(String value) {
    final normalized = normalizeHexInput(value);
    if (normalized != value) {
      widget.controller.value = TextEditingValue(
        text: normalized,
        selection: TextSelection.collapsed(offset: normalized.length),
      );
    }
    widget.onChanged?.call(widget.controller.text);
    _fieldKey.currentState?.validate();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final swatchColor = parseHexColor(widget.controller.text);

    return AppTextFormField(
      fieldKey: _fieldKey,
      label: widget.label,
      controller: widget.controller,
      readOnly: widget.readOnly,
      keyboardType: TextInputType.text,
      textCapitalization: TextCapitalization.characters,
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[#0-9a-fA-F]')),
        LengthLimitingTextInputFormatter(7),
      ],
      prefixIcon: GestureDetector(
        onTap: _openPicker,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: swatchColor ?? Colors.transparent,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: swatchColor != null
                    ? Colors.black12
                    : Theme.of(context).colorScheme.error.withValues(alpha: 0.4),
              ),
            ),
          ),
        ),
      ),
      suffixIcon: IconButton(
        onPressed: widget.readOnly ? null : _openPicker,
        icon: const Icon(Icons.colorize_outlined, size: 20),
        tooltip: widget.label,
      ),
      onChanged: _handleChanged,
      onFieldSubmitted: widget.readOnly ? null : (_) => _openPicker(),
      validator: (value) =>
          validateHexColor(value, invalidMessage: widget.invalidMessage),
    );
  }
}
