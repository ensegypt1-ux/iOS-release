import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../app_text_field.dart';

Future<bool?> showDeleteEntityConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  required String typeConfirmLabel,
  required String confirmPlaceholder,
  required String cancelLabel,
  required String confirmDeleteLabel,
}) {
  return showDialog<bool>(
    context: context,
    builder: (context) => _DeleteEntityConfirmDialog(
      title: title,
      message: message,
      typeConfirmLabel: typeConfirmLabel,
      confirmPlaceholder: confirmPlaceholder,
      cancelLabel: cancelLabel,
      confirmDeleteLabel: confirmDeleteLabel,
    ),
  );
}

class _DeleteEntityConfirmDialog extends StatefulWidget {
  const _DeleteEntityConfirmDialog({
    required this.title,
    required this.message,
    required this.typeConfirmLabel,
    required this.confirmPlaceholder,
    required this.cancelLabel,
    required this.confirmDeleteLabel,
  });

  final String title;
  final String message;
  final String typeConfirmLabel;
  final String confirmPlaceholder;
  final String cancelLabel;
  final String confirmDeleteLabel;

  @override
  State<_DeleteEntityConfirmDialog> createState() =>
      _DeleteEntityConfirmDialogState();
}

class _DeleteEntityConfirmDialogState extends State<_DeleteEntityConfirmDialog> {
  final _controller = TextEditingController();
  bool _deleting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _canDelete =>
      _controller.text.trim() == widget.confirmPlaceholder.trim();

  Future<void> _confirm() async {
    if (!_canDelete || _deleting) return;
    setState(() => _deleting = true);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.message),
            const SizedBox(height: AppSpacing.md),
            Text(
              widget.typeConfirmLabel,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextFormField(
              label: widget.confirmPlaceholder,
              controller: _controller,
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _deleting ? null : () => Navigator.pop(context, false),
          child: Text(widget.cancelLabel),
        ),
        FilledButton(
          onPressed: _canDelete && !_deleting ? _confirm : null,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.error,
          ),
          child: Text(widget.confirmDeleteLabel),
        ),
      ],
    );
  }
}
