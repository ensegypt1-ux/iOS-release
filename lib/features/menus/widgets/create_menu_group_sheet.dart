import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../shared/models/menu.dart';
import '../../../shared/widgets/app_text_field.dart' show AppTextFormField;
import '../../../shared/widgets/ensmenu_notification.dart';
import '../../../theme/app_theme.dart';
import '../data/menu_display_groups.dart';
import '../data/menu_groups_repository.dart';

/// Returns `true` when a group was created.
Future<bool?> showCreateMenuGroupSheet(
  BuildContext context, {
  required List<MenuModel> menus,
  required String locale,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => CreateMenuGroupSheet(menus: menus, locale: locale),
  );
}

class CreateMenuGroupSheet extends ConsumerStatefulWidget {
  const CreateMenuGroupSheet({
    super.key,
    required this.menus,
    required this.locale,
  });

  final List<MenuModel> menus;
  final String locale;

  @override
  ConsumerState<CreateMenuGroupSheet> createState() =>
      _CreateMenuGroupSheetState();
}

class _CreateMenuGroupSheetState extends ConsumerState<CreateMenuGroupSheet> {
  final _nameController = TextEditingController();
  final _selectedIds = <int>{};
  bool _submitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  List<MenuModel> get _available => menusAvailableForGroup(widget.menus);

  bool get _canSubmit =>
      !_submitting &&
      _nameController.text.trim().isNotEmpty &&
      _selectedIds.length >= 2;

  Future<void> _submit() async {
    final s = AppStrings(widget.locale);
    if (!_canSubmit) {
      if (_nameController.text.trim().isEmpty) {
        EnsmenuNotification.warning(context, s.t('menuGroupNameRequired'));
      } else if (_selectedIds.length < 2) {
        EnsmenuNotification.warning(context, s.t('menuGroupNeedTwoMenus'));
      }
      return;
    }

    setState(() => _submitting = true);
    try {
      await ref.read(menuGroupsRepositoryProvider).createGroup(
            name: _nameController.text.trim(),
            menuIds: _selectedIds.toList(),
          );
      if (!mounted) return;
      EnsmenuNotification.success(context, s.t('menuGroupCreateSuccess'));
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      EnsmenuNotification.error(context, e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(widget.locale);
    final isRtl = widget.locale == 'ar';
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final available = _available;

    return Directionality(
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.85,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (context, scrollController) {
            return Column(
              children: [
                const SizedBox(height: 8),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        s.t('menuGroupCreateTitle'),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s.t('menuGroupCreateDescription'),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    children: [
                      AppTextFormField(
                        controller: _nameController,
                        label: s.t('menuGroupNameLabel'),
                        hint: s.t('menuGroupNamePlaceholder'),
                        textInputAction: TextInputAction.done,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        s.t('menuGroupMenusLabel'),
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textSubtle,
                            ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      if (available.length < 2)
                        _HintBox(text: s.t('menuGroupNeedMoreMenus'))
                      else
                        ...available.map((menu) {
                          final selected = _selectedIds.contains(menu.id);
                          return CheckboxListTile(
                            value: selected,
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: Text(
                              menu.localizedName(widget.locale),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              menu.slug,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textSubtle,
                                fontSize: 12,
                              ),
                            ),
                            onChanged: _submitting
                                ? null
                                : (value) {
                                    setState(() {
                                      if (value == true) {
                                        _selectedIds.add(menu.id);
                                      } else {
                                        _selectedIds.remove(menu.id);
                                      }
                                    });
                                  },
                          );
                        }),
                    ],
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          s
                              .t('menuGroupSelectedCount')
                              .replaceAll(
                                '{count}',
                                '${_selectedIds.length}',
                              ),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _submitting
                                    ? null
                                    : () => Navigator.of(context).pop(false),
                                child: Text(s.t('cancel')),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: FilledButton(
                                onPressed: _canSubmit ? _submit : null,
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.accentPurple,
                                ),
                                child: _submitting
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(s.t('menuGroupCreateSubmit')),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _HintBox extends StatelessWidget {
  const _HintBox({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.softPurple,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.accentPurple.withValues(alpha: 0.2)),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
      ),
    );
  }
}
