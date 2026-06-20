import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/l10n/app_strings.dart';
import '../../theme/app_theme.dart';

String ensEgLocaleUrl(String locale) {
  return locale == 'en' ? 'https://ens.eg/en' : 'https://ens.eg/ar';
}

/// Bottom trust strip for Login — ENS.EG + lightweight trust cues.
class AuthScreenFooter extends StatelessWidget {
  const AuthScreenFooter({super.key, required this.locale});

  final String locale;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(locale);

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.borderStrong.withValues(alpha: 0.55),
          ),
          boxShadow: AppShadows.card,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 11),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _TrustStrip(s: s),
              const SizedBox(height: 11),
              _EnsEgLine(locale: locale, s: s),
              const SizedBox(height: 6),
              Text(
                s.t('authEnsTagline'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrustStrip extends StatelessWidget {
  const _TrustStrip({required this.s});

  final AppStrings s;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 6,
      runSpacing: 6,
      children: [
        _TrustChip(
          icon: Icons.lock_outline_rounded,
          label: s.t('authTrustSecure'),
        ),
        _TrustChip(
          icon: Icons.cloud_outlined,
          label: s.t('authTrustCloud'),
        ),
        _TrustChip(
          icon: Icons.speed_rounded,
          label: s.t('authTrustFast'),
        ),
      ],
    );
  }
}

class _TrustChip extends StatelessWidget {
  const _TrustChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.pageBackground,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.primaryDark),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _EnsEgLine extends StatelessWidget {
  const _EnsEgLine({required this.locale, required this.s});

  final String locale;
  final AppStrings s;

  @override
  Widget build(BuildContext context) {
    final label = s.t('ensBrandFooter');
    final parts = label.split('ENS.EG');
    final prefix = parts.isNotEmpty ? parts.first.trim() : label;
    final suffix =
        parts.length > 1 ? parts.sublist(1).join('ENS.EG').trim() : '';

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (prefix.isNotEmpty)
          Text(
            '$prefix ',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        GestureDetector(
          onTap: () async {
            final uri = Uri.parse(ensEgLocaleUrl(locale));
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          },
          child: const Text(
            'ENS.EG',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryDark,
            ),
          ),
        ),
        if (suffix.isNotEmpty)
          Text(
            ' $suffix',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
      ],
    );
  }
}
