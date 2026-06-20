import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../data/contact_constants.dart';
import '../data/contact_page_bundle.dart';
import '../utils/contact_url_launcher.dart';

class ContactPageView extends StatelessWidget {
  const ContactPageView({super.key, required this.bundle});

  final ContactPageBundle bundle;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      children: [
        _ContactHero(bundle: bundle),
        const SizedBox(height: AppSpacing.lg),
        _WhatsAppHeroCard(bundle: bundle),
        const SizedBox(height: AppSpacing.lg),
        _ContactDetailsPanel(bundle: bundle),
        const SizedBox(height: AppSpacing.md),
        _LocationPanel(bundle: bundle),
        const SizedBox(height: AppSpacing.lg),
        _SocialSection(bundle: bundle),
      ],
    );
  }
}

class _ContactHero extends StatelessWidget {
  const _ContactHero({required this.bundle});

  final ContactPageBundle bundle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.softPurple,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.accentPurple.withValues(alpha: 0.2)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.forum_outlined, size: 14, color: AppColors.accentPurple),
              const SizedBox(width: 6),
              Text(
                bundle.eyebrow,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: AppColors.accentPurple,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        RichText(
          text: TextSpan(
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  fontSize: 28,
                  height: 1.15,
                  color: AppColors.textPrimary,
                ),
            children: [
              TextSpan(text: '${bundle.titleBefore} '),
              TextSpan(
                text: bundle.titleHighlight,
                style: const TextStyle(color: AppColors.accentPurple),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          bundle.description,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontSize: 14,
                height: 1.45,
                color: AppColors.textSecondary,
              ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(Icons.forum_outlined, size: 16, color: AppColors.accentPurple),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                bundle.supportNote,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 13,
                      height: 1.4,
                      color: AppColors.textSecondary,
                    ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _WhatsAppHeroCard extends StatelessWidget {
  const _WhatsAppHeroCard({required this.bundle});

  final ContactPageBundle bundle;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => launchContactUrl(
          kContactWhatsAppPrimaryUrl,
          context: context,
        ),
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: const Color(0xFFF0FDF4),
            border: Border.all(color: const Color(0xFFBBF7D0)),
          ),
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bundle.whatsappLabel.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: Color(0xFF15803D),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      bundle.whatsappCta,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      bundle.whatsappDescription,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      bundle.whatsappResponseTime,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF15803D),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: const Color(0xFF16A34A),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF16A34A).withValues(alpha: 0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(Icons.chat_rounded, color: Colors.white, size: 28),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContactDetailsPanel extends StatelessWidget {
  const _ContactDetailsPanel({required this.bundle});

  final ContactPageBundle bundle;

  @override
  Widget build(BuildContext context) {
    return _PanelCard(
      title: bundle.detailsTitle,
      child: Column(
        children: [
          for (var i = 0; i < kContactPanelPhoneRows.length; i++)
            _ContactPhoneRowTile(
              bundle: bundle,
              row: kContactPanelPhoneRows[i],
              showDivider: true,
            ),
          _EmailRow(bundle: bundle),
        ],
      ),
    );
  }
}

class _ContactPhoneRowTile extends StatelessWidget {
  const _ContactPhoneRowTile({
    required this.bundle,
    required this.row,
    required this.showDivider,
  });

  final ContactPageBundle bundle;
  final ContactPhoneRow row;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    if (row.kind == ContactRowKind.linaWhatsapp) {
      return _LinaComingSoonRow(bundle: bundle, showDivider: showDivider);
    }

    final label = phoneRowLabel(bundle, row);

    return _DividerWrap(
      showDivider: showDivider,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _IconBadge(icon: Icons.phone_outlined),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label.toUpperCase(),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                              color: AppColors.textSubtle,
                            ),
                      ),
                      const SizedBox(height: 2),
                      GestureDetector(
                        onTap: row.telHref != null
                            ? () => launchPhoneCall(context, row.value)
                            : null,
                        child: Text(
                          row.value,
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (row.telHref != null)
                  _CompactAction(
                    label: bundle.actions.call,
                    icon: Icons.phone,
                    variant: _ActionVariant.call,
                    onTap: () => launchPhoneCall(context, row.value),
                  ),
                if (row.whatsappHref != null)
                  _CompactAction(
                    label: bundle.actions.whatsapp,
                    icon: Icons.chat_rounded,
                    variant: _ActionVariant.whatsapp,
                    onTap: () => launchContactUrl(
                      row.whatsappHref!,
                      context: context,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LinaComingSoonRow extends StatelessWidget {
  const _LinaComingSoonRow({
    required this.bundle,
    required this.showDivider,
  });

  final ContactPageBundle bundle;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final lina = bundle.linaWhatsapp;

    return _DividerWrap(
      showDivider: showDivider,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: AppColors.pageBackground,
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFF22C55E).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFF22C55E).withValues(alpha: 0.25),
                  ),
                ),
                child: const Icon(Icons.chat_rounded, size: 18, color: Color(0xFF16A34A)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          lina.name,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        _MiniBadge(label: lina.badge, green: true),
                        _MiniBadge(label: lina.aiBadge, green: false),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      lina.subtitle,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmailRow extends StatelessWidget {
  const _EmailRow({required this.bundle});

  final ContactPageBundle bundle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _IconBadge(icon: Icons.mail_outline_rounded),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bundle.labels.email.toUpperCase(),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: AppColors.textSubtle,
                      ),
                ),
                const SizedBox(height: 2),
                GestureDetector(
                  onTap: () => launchEmail(context, kEnsMenuSupportEmail),
                  child: Text(
                    kEnsMenuSupportEmail,
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationPanel extends StatelessWidget {
  const _LocationPanel({required this.bundle});

  final ContactPageBundle bundle;

  void _openMaps(BuildContext context) =>
      launchContactUrl(kEnsMenuMapExternalUrl, context: context);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    bundle.labels.location.toUpperCase(),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: AppColors.accentPurple,
                        ),
                  ),
                ),
                const _IconBadge(icon: Icons.location_on_outlined),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _IconBadge(icon: Icons.place_outlined),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            bundle.labels.address.toUpperCase(),
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                  color: AppColors.textSubtle,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            bundle.footerLocation,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              height: 1.2,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            bundle.locationDescription,
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.45,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _FullWidthMapAction(
                  label: bundle.actions.openInGoogleMaps,
                  onTap: () => _openMaps(context),
                ),
                const SizedBox(height: 8),
                Text(
                  bundle.mapsTapHint,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSubtle,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FullWidthMapAction extends StatelessWidget {
  const _FullWidthMapAction({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.softPurple,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Ink(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.accentPurple.withValues(alpha: 0.35)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.open_in_new_rounded, size: 18, color: AppColors.accentPurple),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.accentPurple,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SocialSection extends StatelessWidget {
  const _SocialSection({required this.bundle});

  final ContactPageBundle bundle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          bundle.socialTitle.toUpperCase(),
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                color: AppColors.accentPurple,
              ),
        ),
        const SizedBox(height: AppSpacing.sm),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.35,
          ),
          itemCount: kContactSocialLinks.length,
          itemBuilder: (context, index) {
            final social = kContactSocialLinks[index];
            return Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                onTap: () => launchContactUrl(social.href, context: context),
                borderRadius: BorderRadius.circular(16),
                child: Ink(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppColors.softPurple,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(social.icon, color: AppColors.accentPurple, size: 20),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        social.name,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _PanelCard extends StatelessWidget {
  const _PanelCard({
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Text(
              title.toUpperCase(),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: AppColors.accentPurple,
                  ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: child,
          ),
        ],
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  const _IconBadge({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: AppColors.softPurple,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.accentPurple.withValues(alpha: 0.15)),
      ),
      child: Icon(icon, size: 18, color: AppColors.accentPurple),
    );
  }
}

enum _ActionVariant { call, whatsapp, map }

class _CompactAction extends StatelessWidget {
  const _CompactAction({
    required this.label,
    required this.icon,
    required this.variant,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final _ActionVariant variant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isCall = variant == _ActionVariant.call;
    final isWhatsapp = variant == _ActionVariant.whatsapp;
    final isMap = variant == _ActionVariant.map;

    return Material(
      color: isCall
          ? AppColors.accentPurple
          : isWhatsapp
              ? const Color(0xFF22C55E).withValues(alpha: 0.1)
              : AppColors.pageBackground,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: isWhatsapp
                ? Border.all(color: const Color(0xFF22C55E).withValues(alpha: 0.25))
                : isMap
                    ? Border.all(color: AppColors.border)
                    : null,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 12,
                color: isCall
                    ? Colors.white
                    : isWhatsapp
                        ? const Color(0xFF15803D)
                        : AppColors.textSecondary,
              ),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isCall
                      ? Colors.white
                      : isWhatsapp
                          ? const Color(0xFF15803D)
                          : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({required this.label, required this.green});

  final String label;
  final bool green;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: green
            ? const Color(0xFF22C55E).withValues(alpha: 0.1)
            : AppColors.accentPurple.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: green
              ? const Color(0xFF22C55E).withValues(alpha: 0.25)
              : AppColors.accentPurple.withValues(alpha: 0.25),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: green ? const Color(0xFF15803D) : AppColors.accentPurple,
        ),
      ),
    );
  }
}

class _DividerWrap extends StatelessWidget {
  const _DividerWrap({required this.showDivider, required this.child});

  final bool showDivider;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        child,
        if (showDivider)
          Divider(height: 1, color: AppColors.border.withValues(alpha: 0.8)),
      ],
    );
  }
}
