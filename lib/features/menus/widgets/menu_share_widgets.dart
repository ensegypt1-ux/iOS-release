import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../features/subscription/widgets/subscription_ui_tokens.dart';
import '../../../theme/app_theme.dart';

class ShareHeroQrCard extends StatelessWidget {
  const ShareHeroQrCard({
    super.key,
    required this.menuName,
    required this.qrUrl,
    required this.qrScans,
    required this.embeddedImage,
    required this.scanLabel,
    required this.poweredByLabel,
  });

  final String menuName;
  final String qrUrl;
  final int qrScans;
  final ImageProvider? embeddedImage;
  final String scanLabel;
  final String poweredByLabel;

  static const double _qrSize = 168;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 300),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: SubSpacing.md,
            vertical: SubSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(SubRadii.card),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.9)),
            boxShadow: SubShadows.card(context),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.border.withValues(alpha: 0.8),
                  ),
                ),
                child: QrImageView(
                  data: qrUrl,
                  size: _qrSize,
                  embeddedImage: embeddedImage,
                  embeddedImageStyle: const QrEmbeddedImageStyle(
                    size: Size(36, 36),
                  ),
                ),
              ),
              const SizedBox(height: SubSpacing.xs),
              Text(
                menuName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: SubSpacing.xxs),
              Text(
                '$scanLabel · $qrScans',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                poweredByLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.textSubtle,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ShareActionGrid extends StatelessWidget {
  const ShareActionGrid({
    super.key,
    required this.actions,
  });

  final List<ShareActionItem> actions;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = (constraints.maxWidth - SubSpacing.xs) / 2;
        return Wrap(
          spacing: SubSpacing.xs,
          runSpacing: SubSpacing.xs,
          children: actions
              .map(
                (action) => SizedBox(
                  width: itemWidth,
                  child: _ShareActionTile(action: action),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class ShareActionItem {
  const ShareActionItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.loading = false,
    this.enabled = true,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool loading;
  final bool enabled;
}

class _ShareActionTile extends StatelessWidget {
  const _ShareActionTile({required this.action});

  final ShareActionItem action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final disabled = !action.enabled || action.onTap == null;

    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(SubRadii.chip),
      child: InkWell(
        onTap: action.loading || disabled ? null : action.onTap,
        borderRadius: BorderRadius.circular(SubRadii.chip),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(SubRadii.chip),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: AppColors.textPrimary.withValues(alpha: 0.03),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: SubSpacing.xs,
              vertical: SubSpacing.sm,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (action.loading)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  Icon(
                    action.icon,
                    size: 22,
                    color: disabled
                        ? AppColors.textSubtle
                        : theme.colorScheme.primary,
                  ),
                const SizedBox(height: SubSpacing.xxs),
                Text(
                  action.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: disabled
                        ? AppColors.textSubtle
                        : AppColors.textPrimary,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ShareLinkCopyCard extends StatelessWidget {
  const ShareLinkCopyCard({
    super.key,
    required this.label,
    required this.value,
    required this.copyLabel,
    required this.copiedMessage,
  });

  final String label;
  final String value;
  final String copyLabel;
  final String copiedMessage;

  Future<void> _copy(BuildContext context) async {
    if (value.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: value));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(copiedMessage),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(SubSpacing.md),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final display = value.isEmpty ? '—' : value;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        SubSpacing.sm,
        SubSpacing.xs + 2,
        SubSpacing.xs,
        SubSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(SubRadii.chip),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: subSectionLabel(context),
          ),
          const SizedBox(height: SubSpacing.xxs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  display,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.ltr,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    height: 1.25,
                  ),
                ),
              ),
              const SizedBox(width: SubSpacing.xxs),
              IconButton(
                onPressed: value.isEmpty ? null : () => _copy(context),
                icon: const Icon(Icons.copy_rounded, size: 18),
                tooltip: copyLabel,
                visualDensity: VisualDensity.compact,
                style: IconButton.styleFrom(
                  minimumSize: const Size(36, 36),
                  backgroundColor: AppColors.pageBackground,
                  foregroundColor: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ShareTipsCard extends StatelessWidget {
  const ShareTipsCard({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(SubSpacing.sm),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(SubRadii.chip),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.lightbulb_outline_rounded,
            size: 16,
            color: theme.colorScheme.primary.withValues(alpha: 0.8),
          ),
          const SizedBox(width: SubSpacing.xs),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class ShareSectionHeader extends StatelessWidget {
  const ShareSectionHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: SubSpacing.xs),
      child: Text(title, style: subSectionLabel(context)),
    );
  }
}

class ShareLoadingHero extends StatelessWidget {
  const ShareLoadingHero({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 200,
            padding: const EdgeInsets.all(SubSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(SubRadii.card),
              border: Border.all(color: AppColors.border),
            ),
            child: const AspectRatio(
              aspectRatio: 1,
              child: Center(
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
          const SizedBox(height: SubSpacing.sm),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class ShareErrorPanel extends StatelessWidget {
  const ShareErrorPanel({
    super.key,
    required this.title,
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String title;
  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: SubSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.qr_code_2_outlined,
              size: 40,
              color: AppColors.textSubtle,
            ),
            const SizedBox(height: SubSpacing.sm),
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: SubSpacing.xxs),
            Text(
              message,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: SubSpacing.sm),
            FilledButton(
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 20),
              ),
              child: Text(retryLabel),
            ),
          ],
        ),
      ),
    );
  }
}
