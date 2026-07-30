import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/updates/app_version_info.dart';
import '../../theme/app_theme.dart';

Future<void> showAppUpdateDialog({
  required BuildContext context,
  required AppStrings strings,
  required AppUpdateKind kind,
  required String latestVersion,
  required List<String> releaseNotes,
  required Future<void> Function() onUpdate,
}) {
  assert(kind != AppUpdateKind.none);

  return showDialog<void>(
    context: context,
    barrierDismissible: kind != AppUpdateKind.force,
    builder: (dialogContext) => PopScope(
      canPop: kind != AppUpdateKind.force,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && kind == AppUpdateKind.force) {
          // Block back / system dismiss for forced updates.
        }
      },
      child: _AppUpdateDialog(
        strings: strings,
        kind: kind,
        latestVersion: latestVersion,
        releaseNotes: releaseNotes,
        onUpdate: onUpdate,
      ),
    ),
  );
}

class _AppUpdateDialog extends StatefulWidget {
  const _AppUpdateDialog({
    required this.strings,
    required this.kind,
    required this.latestVersion,
    required this.releaseNotes,
    required this.onUpdate,
  });

  final AppStrings strings;
  final AppUpdateKind kind;
  final String latestVersion;
  final List<String> releaseNotes;
  final Future<void> Function() onUpdate;

  @override
  State<_AppUpdateDialog> createState() => _AppUpdateDialogState();
}

class _AppUpdateDialogState extends State<_AppUpdateDialog> {
  bool _opening = false;

  bool get _force => widget.kind == AppUpdateKind.force;

  Future<void> _handleUpdate() async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      await widget.onUpdate();
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final title = _force
        ? s.t('appUpdateRequiredTitle')
        : s.t('appUpdateAvailableTitle');
    final message = (_force
            ? s.t('appUpdateRequiredMessage')
            : s.t('appUpdateAvailableMessage'))
        .replaceAll('{version}', widget.latestVersion);

    return AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message),
            if (widget.releaseNotes.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                s.t('appUpdateReleaseNotes'),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final note in widget.releaseNotes)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('• $note'),
                ),
            ],
          ],
        ),
      ),
      actions: [
        if (!_force)
          TextButton(
            onPressed: _opening ? null : () => Navigator.of(context).pop(),
            child: Text(s.t('appUpdateLater')),
          ),
        FilledButton(
          onPressed: _opening ? null : _handleUpdate,
          child: _opening
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(s.t('appUpdateNow')),
        ),
      ],
    );
  }
}
