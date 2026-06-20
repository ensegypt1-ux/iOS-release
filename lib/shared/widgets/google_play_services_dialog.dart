import 'package:flutter/material.dart';

import '../../core/auth/google_play_services_checker.dart';
import '../../core/l10n/app_strings.dart';
import '../../theme/app_theme.dart';

Future<void> showGooglePlayServicesDialog({
  required BuildContext context,
  required GooglePlayServicesIssue issue,
  required AppStrings strings,
  required Future<bool> Function() onResolve,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => _GooglePlayServicesDialog(
      issue: issue,
      strings: strings,
      onResolve: onResolve,
    ),
  );
}

class _GooglePlayServicesDialog extends StatefulWidget {
  const _GooglePlayServicesDialog({
    required this.issue,
    required this.strings,
    required this.onResolve,
  });

  final GooglePlayServicesIssue issue;
  final AppStrings strings;
  final Future<bool> Function() onResolve;

  @override
  State<_GooglePlayServicesDialog> createState() =>
      _GooglePlayServicesDialogState();
}

class _GooglePlayServicesDialogState extends State<_GooglePlayServicesDialog> {
  bool _resolving = false;

  bool get _canResolve =>
      widget.issue != GooglePlayServicesIssue.updating &&
      widget.issue != GooglePlayServicesIssue.unknown;

  String get _messageKey {
    switch (widget.issue) {
      case GooglePlayServicesIssue.missing:
        return 'googlePlayServicesMissingMessage';
      case GooglePlayServicesIssue.outdated:
        return 'googlePlayServicesOutdatedMessage';
      case GooglePlayServicesIssue.disabled:
        return 'googlePlayServicesDisabledMessage';
      case GooglePlayServicesIssue.updating:
        return 'googlePlayServicesUpdatingMessage';
      case GooglePlayServicesIssue.invalid:
        return 'googlePlayServicesInvalidMessage';
      case GooglePlayServicesIssue.unknown:
        return 'googlePlayServicesUnknownMessage';
    }
  }

  String get _actionLabelKey {
    switch (widget.issue) {
      case GooglePlayServicesIssue.disabled:
        return 'enableGooglePlayServices';
      case GooglePlayServicesIssue.missing:
      case GooglePlayServicesIssue.outdated:
      case GooglePlayServicesIssue.invalid:
        return 'updateGooglePlayServices';
      case GooglePlayServicesIssue.updating:
      case GooglePlayServicesIssue.unknown:
        return 'ok';
    }
  }

  Future<void> _handleResolve() async {
    if (_resolving) return;

    if (!_canResolve) {
      if (mounted) Navigator.of(context).pop();
      return;
    }

    setState(() => _resolving = true);
    try {
      await widget.onResolve();
    } finally {
      if (mounted) {
        setState(() => _resolving = false);
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;

    return AlertDialog(
      title: Text(s.t('googlePlayServicesRequiredTitle')),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(s.t(_messageKey)),
            const SizedBox(height: AppSpacing.sm),
            Text(
              s.t('googleSignInUseEmailInstead'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _resolving ? null : () => Navigator.of(context).pop(),
          child: Text(s.t('cancel')),
        ),
        FilledButton(
          onPressed: _resolving ? null : _handleResolve,
          child: _resolving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(s.t(_actionLabelKey)),
        ),
      ],
    );
  }
}
