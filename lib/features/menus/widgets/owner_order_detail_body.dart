import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../theme/app_theme.dart';
import '../models/table_order_detail.dart';
import '../utils/order_charges.dart';
import '../utils/table_order_utils.dart';

/// Shared polished order detail body for table + delivery Owner sheets.
class OwnerOrderDetailBody extends StatelessWidget {
  const OwnerOrderDetailBody({
    super.key,
    required this.detail,
    required this.status,
    required this.s,
    required this.locale,
    required this.currencySuffix,
    this.accent = AppColors.accentPurple,
    this.showDeliveryFields = false,
    this.zoneLabel,
  });

  final TableOrderDetail detail;
  final String status;
  final AppStrings s;
  final String locale;
  final String currencySuffix;
  final Color accent;
  final bool showDeliveryFields;
  final String? zoneLabel;

  String _money(num? value) =>
      formatOrderMoney(value, currencySuffix: currencySuffix);

  @override
  Widget build(BuildContext context) {
    final charges = resolveChargesForDetail(detail);
    final statusColors = orderStatusColors(status);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                '${s.t('orderIdLabel')} #${detail.orderId}',
                softWrap: true,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: statusColors.bg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                orderStatusLabel(status, locale),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: statusColors.fg,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _SectionCard(
          accent: accent,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                showDeliveryFields
                    ? s.t('onlineOrdersDeliveryDetailsTitle')
                    : s.t('orderDetailsSection'),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              if (detail.tableNumber?.trim().isNotEmpty == true)
                _InfoRow(
                  label: s.t('tableLabel'),
                  value: detail.tableNumber!.trim(),
                ),
              if (detail.customerName?.trim().isNotEmpty == true)
                _InfoRow(
                  label: s.t('customerLabel'),
                  value: detail.customerName!.trim(),
                ),
              if (detail.customerPhone?.trim().isNotEmpty == true)
                _InfoRow(
                  label: s.t('onlineOrdersColPhone'),
                  value: detail.customerPhone!.trim(),
                  ltrValue: true,
                ),
              if (showDeliveryFields &&
                  detail.customerAddress?.trim().isNotEmpty == true)
                _InfoRow(
                  label: s.t('onlineOrdersColAddress'),
                  value: detail.customerAddress!.trim(),
                ),
              if (showDeliveryFields && zoneLabel != null)
                _InfoRow(
                  label: s.t('onlineOrdersDetailsZone'),
                  value: zoneLabel!,
                ),
              if (detail.deliveryNotes?.trim().isNotEmpty == true)
                _InfoRow(
                  label: s.t('onlineOrdersColNotes'),
                  value: detail.deliveryNotes!.trim(),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _SectionCard(
          accent: accent,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.t('itemsLabel'),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              if (detail.items.isEmpty)
                Text(
                  s.t('onlineOrdersNotProvided'),
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                )
              else
                ...detail.items.map((item) {
                  final line = item.total ?? item.price;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(minWidth: 36),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${formatOrderQuantity(item.quantity)}×',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: accent,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            item.name?.trim().isNotEmpty == true
                                ? item.name!.trim()
                                : '—',
                            softWrap: true,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              height: 1.3,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _money(line),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _ChargesCard(charges: charges, s: s, money: _money, accent: accent),
        if (detail.actions.isNotEmpty) ...[
          const SizedBox(height: 12),
          _SectionCard(
            accent: accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('orderTimeline'),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                ...detail.actions.map((a) {
                  final label = locale == 'ar' ? a.summaryAr : a.summaryEn;
                  final actorName = orderActionActorName(
                    a,
                    customerName: detail.customerName,
                  );
                  final actorLabel = isGuestOrderAction(a)
                      ? s.t('customerLabel')
                      : s.t('orderStaffLabel');
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label?.trim().isNotEmpty == true
                              ? label!.trim()
                              : (a.action ?? ''),
                          softWrap: true,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (actorName != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            '$actorLabel: $actorName',
                            softWrap: true,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                        if (a.time != null)
                          Text(
                            a.time!,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSubtle,
                            ),
                          ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _ChargesCard extends StatelessWidget {
  const _ChargesCard({
    required this.charges,
    required this.s,
    required this.money,
    required this.accent,
  });

  final OrderChargesBreakdown charges;
  final AppStrings s;
  final String Function(num?) money;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.18)),
      ),
      child: Column(
        children: [
          if (charges.hasExtraCharges) ...[
            _ChargeLine(
              label: s.t('orderSubtotalLabel'),
              value: money(charges.itemsSubtotal),
            ),
            if (charges.taxAmount > 0)
              _ChargeLine(
                label: charges.taxPercent != null
                    ? '${s.t('orderTaxLabel')} (${charges.taxPercent!.toStringAsFixed(charges.taxPercent! % 1 == 0 ? 0 : 1)}%)'
                    : s.t('orderTaxLabel'),
                value: money(charges.taxAmount),
              ),
            if (charges.serviceAmount > 0)
              _ChargeLine(
                label: charges.servicePercent != null
                    ? '${s.t('orderServiceLabel')} (${charges.servicePercent!.toStringAsFixed(charges.servicePercent! % 1 == 0 ? 0 : 1)}%)'
                    : s.t('orderServiceLabel'),
                value: money(charges.serviceAmount),
              ),
            if (charges.deliveryFee > 0)
              _ChargeLine(
                label: s.t('onlineOrdersDetailsDeliveryFee'),
                value: money(charges.deliveryFee),
              ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Divider(height: 1),
            ),
          ],
          Row(
            children: [
              Expanded(
                child: Text(
                  s.t('totalLabel'),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                money(charges.grandTotal),
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChargeLine extends StatelessWidget {
  const _ChargeLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              softWrap: true,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child, required this.accent});

  final Widget child;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: child,
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.ltrValue = false,
  });

  final String label;
  final String value;
  final bool ltrValue;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88,
            child: Text(
              label,
              softWrap: true,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSubtle,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              softWrap: true,
              textDirection: ltrValue ? TextDirection.ltr : null,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.35,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
