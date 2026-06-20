import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/network/owner_api_client.dart';
import '../../theme/app_theme.dart';

class LocaleToggle extends ConsumerWidget {
  const LocaleToggle({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    final s = AppStrings(locale);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(compact ? 8 : 10),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: EdgeInsets.all(compact ? 2 : 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _LanguageChip(
              label: compact ? 'AR' : s.t('languageArabic'),
              isSelected: locale == 'ar',
              onTap: () => ref.read(localeProvider.notifier).setLocale('ar'),
              compact: compact,
            ),
            _LanguageChip(
              label: compact ? 'EN' : s.t('languageEnglish'),
              isSelected: locale == 'en',
              onTap: () => ref.read(localeProvider.notifier).setLocale('en'),
              compact: compact,
            ),
          ],
        ),
      ),
    );
  }
}

class _LanguageChip extends StatelessWidget {
  const _LanguageChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.compact = false,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? AppColors.accentPurple : Colors.transparent,
      borderRadius: BorderRadius.circular(compact ? 6 : 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(compact ? 6 : 8),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 8 : 10,
            vertical: compact ? 5 : 6,
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: isSelected ? Colors.white : AppColors.textSecondary,
                  fontSize: compact ? 11 : 12,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
      ),
    );
  }
}
