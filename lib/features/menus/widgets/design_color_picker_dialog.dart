import 'package:flutter/material.dart';

import '../../../shared/widgets/catalog_responsive.dart';
import '../../../theme/app_theme.dart';
import 'design_color_utils.dart';

Future<Color?> showDesignColorPickerDialog(
  BuildContext context, {
  required Color initialColor,
}) {
  return showDialog<Color>(
    context: context,
    builder: (context) => _DesignColorPickerDialog(initialColor: initialColor),
  );
}

class _DesignColorPickerDialog extends StatefulWidget {
  const _DesignColorPickerDialog({required this.initialColor});

  final Color initialColor;

  @override
  State<_DesignColorPickerDialog> createState() =>
      _DesignColorPickerDialogState();
}

class _DesignColorPickerDialogState extends State<_DesignColorPickerDialog> {
  late HSVColor _hsv;

  @override
  void initState() {
    super.initState();
    _hsv = HSVColor.fromColor(widget.initialColor);
  }

  void _updateColor(HSVColor value) {
    setState(() => _hsv = value);
  }

  @override
  Widget build(BuildContext context) {
    final color = _hsv.toColor();
    final hex = formatStoredColorToHex(
      '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}',
    );

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      content: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: dialogContentMaxWidth(context),
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return GestureDetector(
                      onPanDown: (d) =>
                          _handleSaturation(d.localPosition, constraints),
                      onPanUpdate: (d) =>
                          _handleSaturation(d.localPosition, constraints),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [
                              Colors.white,
                              HSVColor.fromAHSV(1, _hsv.hue, 1, 1).toColor(),
                            ],
                          ),
                        ),
                        child: Stack(
                          children: [
                            const DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.all(
                                  Radius.circular(12),
                                ),
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Colors.transparent, Colors.black],
                                ),
                              ),
                            ),
                            Positioned(
                              left:
                                  (_hsv.saturation * constraints.maxWidth) - 8,
                              top:
                                  ((1 - _hsv.value) * constraints.maxHeight) -
                                  8,
                              child: Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Colors.black26,
                                      blurRadius: 2,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(trackHeight: 12),
                child: Slider(
                  value: _hsv.hue,
                  min: 0,
                  max: 360,
                  onChanged: (hue) => _updateColor(_hsv.withHue(hue)),
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    hex,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, color),
          child: Text(MaterialLocalizations.of(context).okButtonLabel),
        ),
      ],
    );
  }

  void _handleSaturation(Offset local, BoxConstraints constraints) {
    final w = constraints.maxWidth;
    final h = constraints.maxHeight;
    if (w <= 0 || h <= 0) return;
    final s = (local.dx / w).clamp(0.0, 1.0);
    final v = (1 - (local.dy / h)).clamp(0.0, 1.0);
    _updateColor(_hsv.withSaturation(s).withValue(v));
  }
}
