import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/network/owner_api_client.dart';
import '../../../theme/app_theme.dart';
import '../data/tables_repository.dart';

/// Shows a confirmation dialog, deletes the table via [TablesRepository], and
/// returns `true` only after a successful delete.
Future<bool> confirmAndDeleteTable({
  required BuildContext context,
  required WidgetRef ref,
  required int menuId,
  required int tableId,
  String? tableNumber,
}) async {
  final deleted = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (_) => _DeleteTableConfirmDialog(
      menuId: menuId,
      tableId: tableId,
      tableNumber: tableNumber,
    ),
  );
  return deleted == true;
}

class _DeleteTableConfirmDialog extends ConsumerStatefulWidget {
  const _DeleteTableConfirmDialog({
    required this.menuId,
    required this.tableId,
    this.tableNumber,
  });

  final int menuId;
  final int tableId;
  final String? tableNumber;

  @override
  ConsumerState<_DeleteTableConfirmDialog> createState() =>
      _DeleteTableConfirmDialogState();
}

class _DeleteTableConfirmDialogState
    extends ConsumerState<_DeleteTableConfirmDialog> {
  bool _deleting = false;
  String? _error;

  Future<void> _delete() async {
    setState(() {
      _deleting = true;
      _error = null;
    });
    try {
      await ref.read(tablesRepositoryProvider).deleteTable(
            widget.menuId,
            widget.tableId,
            entityName: widget.tableNumber,
          );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _deleting = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(ref.watch(localeProvider));

    return AlertDialog(
      title: Text(s.t('deleteTableTitle')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(s.t('deleteTableMessage')),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: const TextStyle(color: AppColors.error, fontSize: 13),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _deleting ? null : () => Navigator.pop(context, false),
          child: Text(s.t('cancel')),
        ),
        FilledButton(
          onPressed: _deleting ? null : _delete,
          style: FilledButton.styleFrom(backgroundColor: AppColors.error),
          child: _deleting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(s.t('delete')),
        ),
      ],
    );
  }
}
