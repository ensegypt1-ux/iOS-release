import '../../../core/l10n/app_strings.dart';

/// Mirrors `src/components/Pricing/pricingComparisonTypes.ts`.
typedef PricingCellValue = Object;

enum PricingPlanId { free, pro, custom }

class PricingComparisonRow {
  const PricingComparisonRow({
    required this.id,
    required this.label,
    required this.free,
    required this.pro,
    required this.custom,
  });

  final String id;
  final String label;
  final PricingCellValue free;
  final PricingCellValue pro;
  final PricingCellValue custom;

  PricingCellValue valueFor(PricingPlanId plan) => switch (plan) {
        PricingPlanId.free => free,
        PricingPlanId.pro => pro,
        PricingPlanId.custom => custom,
      };
}

/// Mirrors `PricingComparisonPage.tsx` static fallbacks.
const double kStaticProMonthlyEgp = 499;
const double kStaticProYearlyEgp = 5988;
const double kStaticProFirstMonthlyEgp = 99;
const double kStaticProFirstYearlyEgp = 5489;

const kStaticFreePlanMaxMenus = 1;
const kStaticProPlanMaxMenus = 4;
const kStaticFreePlanHasAds = false;
const kStaticProPlanHasAds = true;

const kCustomTableFeatureKeys = [
  'waiterRequest',
  'billRequest',
  'deliveryMaps',
  'newLanguages',
  'onlinePayment',
];

/// Mirrors `PRIMARY_MOBILE_ROW_IDS`.
const kPrimaryMobileRowIds = [
  'rowMenus',
  'rowSmartQr',
  'rowAiWaiter',
  'rowTableOrderingQr',
  'rowStaffTables',
  'rowMultiLanguage',
  'rowSupport',
];

/// Top conversion bullets on the owner upgrade screen (strongest Pro value props).
const kConversionHighlightIds = [
  'rowMenus',
  'rowTableOrderingQr',
  'rowStaffTables',
  'rowAiWaiter',
  'rowMultiLanguage',
];

const kOrderedRowIds = [
  'rowBillingCycle',
  'rowMenus',
  'rowProducts',
  'rowGuestMenu',
  'rowSmartQr',
  'rowDashboard',
  'rowPhotoLibrary',
  'rowHostingSecurity',
  'rowPlatformUpdates',
  'rowAiMenuImport',
  'rowAiSuggestions',
  'rowAiWaiter',
  'rowTableOrderingQr',
  'rowLiveNotifications',
  'rowStaffNotifications',
  'rowStaffTables',
  'rowStaffMobileApp',
  'rowMultiLanguage',
  'rowDesign',
  'rowAds',
  'rowSupport',
  'customFeature.waiterRequest',
  'customFeature.billRequest',
  'customFeature.deliveryMaps',
  'customFeature.newLanguages',
  'customFeature.onlinePayment',
];

class PricingComparisonSection {
  const PricingComparisonSection({
    required this.startRowId,
    required this.titleKey,
  });

  final String startRowId;
  final String titleKey;
}

const kPricingComparisonSections = [
  PricingComparisonSection(
    startRowId: 'rowBillingCycle',
    titleKey: 'pricingSectionCoreFeatures',
  ),
  PricingComparisonSection(
    startRowId: 'rowAiMenuImport',
    titleKey: 'pricingSectionAiFeatures',
  ),
  PricingComparisonSection(
    startRowId: 'rowTableOrderingQr',
    titleKey: 'pricingSectionLiveOrdering',
  ),
  PricingComparisonSection(
    startRowId: 'rowDesign',
    titleKey: 'pricingSectionPremiumFeatures',
  ),
];

const kMobileComparisonSections = [
  PricingComparisonSection(
    startRowId: 'rowBillingCycle',
    titleKey: 'pricingSectionCoreFeatures',
  ),
  PricingComparisonSection(
    startRowId: 'rowAiMenuImport',
    titleKey: 'pricingSectionAiFeatures',
  ),
  PricingComparisonSection(
    startRowId: 'rowTableOrderingQr',
    titleKey: 'pricingSectionLiveOrdering',
  ),
  PricingComparisonSection(
    startRowId: 'rowDesign',
    titleKey: 'pricingSectionPremiumFeatures',
  ),
];

const kPricingPageSections = [
  PricingComparisonSection(
    startRowId: 'rowBillingCycle',
    titleKey: 'pricingSectionCoreFeatures',
  ),
  PricingComparisonSection(
    startRowId: 'rowAiMenuImport',
    titleKey: 'pricingSectionAiFeatures',
  ),
  PricingComparisonSection(
    startRowId: 'rowTableOrderingQr',
    titleKey: 'pricingSectionLiveOrdering',
  ),
  PricingComparisonSection(
    startRowId: 'rowDesign',
    titleKey: 'pricingSectionPremiumFeatures',
  ),
  PricingComparisonSection(
    startRowId: 'customFeature.waiterRequest',
    titleKey: 'pricingSectionAdvancedBusiness',
  ),
];

const kMobilePlanOrder = [
  PricingPlanId.free,
  PricingPlanId.pro,
  PricingPlanId.custom,
];

/// Plans shown in the Free vs Pro comparison table (no Custom column).
const kComparisonTablePlanOrder = [
  PricingPlanId.free,
  PricingPlanId.pro,
];

const kPaymentMethodIds = [
  'visa',
  'vodafoneCash',
  'orangeMoney',
  'etisalatCash',
];

/// Mirrors web `baseRows` + `orderedRowIds` assembly in `PricingComparisonPage`.
List<PricingComparisonRow> buildPricingComparisonRows(AppStrings s) {
  final tBasic = s.t('pricingCellBasic');

  final baseRows = <PricingComparisonRow>[
    PricingComparisonRow(
      id: 'rowBillingCycle',
      label: s.t('pricingRowBillingCycle'),
      free: s.t('pricingBillingFree'),
      pro: s.t('pricingBillingProShort'),
      custom: s.t('pricingBillingCustom'),
    ),
    PricingComparisonRow(
      id: 'rowMenus',
      label: s.t('pricingRowMenus'),
      free: kStaticFreePlanMaxMenus,
      pro: kStaticProPlanMaxMenus,
      custom: s.t('pricingCellUnlimited'),
    ),
    PricingComparisonRow(
      id: 'rowProducts',
      label: s.t('pricingRowProducts'),
      free: s.t('pricingLimited'),
      pro: s.t('pricingLimited'),
      custom: s.t('pricingCellNegotiable'),
    ),
    PricingComparisonRow(
      id: 'rowSmartQr',
      label: s.t('pricingRowSmartQr'),
      free: true,
      pro: true,
      custom: true,
    ),
    PricingComparisonRow(
      id: 'rowGuestMenu',
      label: s.t('pricingRowGuestMenu'),
      free: true,
      pro: true,
      custom: true,
    ),
    PricingComparisonRow(
      id: 'rowAiMenuImport',
      label: s.t('pricingRowAiMenuImport'),
      free: tBasic,
      pro: true,
      custom: true,
    ),
    PricingComparisonRow(
      id: 'rowAiSuggestions',
      label: s.t('pricingRowAiSuggestions'),
      free: true,
      pro: true,
      custom: true,
    ),
    PricingComparisonRow(
      id: 'rowAiWaiter',
      label: s.t('pricingRowAiWaiter'),
      free: s.t('pricingAiFree'),
      pro: s.t('pricingAiPro'),
      custom: s.t('pricingAiCustom'),
    ),
    PricingComparisonRow(
      id: 'rowTableOrderingQr',
      label: s.t('pricingRowTableOrderingQr'),
      free: false,
      pro: true,
      custom: true,
    ),
    PricingComparisonRow(
      id: 'rowLiveNotifications',
      label: s.t('pricingRowLiveNotifications'),
      free: false,
      pro: true,
      custom: true,
    ),
    PricingComparisonRow(
      id: 'rowPhotoLibrary',
      label: s.t('pricingRowPhotoLibrary'),
      free: true,
      pro: true,
      custom: true,
    ),
    PricingComparisonRow(
      id: 'rowMultiLanguage',
      label: s.t('pricingRowMultiLanguage'),
      free: false,
      pro: true,
      custom: true,
    ),
    PricingComparisonRow(
      id: 'rowDashboard',
      label: s.t('pricingRowDashboard'),
      free: true,
      pro: true,
      custom: true,
    ),
    PricingComparisonRow(
      id: 'rowStaffTables',
      label: s.t('pricingRowStaffTables'),
      free: false,
      pro: true,
      custom: true,
    ),
    PricingComparisonRow(
      id: 'rowStaffMobileApp',
      label: s.t('pricingRowStaffMobileApp'),
      free: false,
      pro: true,
      custom: true,
    ),
    PricingComparisonRow(
      id: 'rowStaffNotifications',
      label: s.t('pricingRowStaffNotifications'),
      free: false,
      pro: true,
      custom: true,
    ),
    PricingComparisonRow(
      id: 'rowPlatformUpdates',
      label: s.t('pricingRowPlatformUpdates'),
      free: true,
      pro: true,
      custom: true,
    ),
    PricingComparisonRow(
      id: 'rowHostingSecurity',
      label: s.t('pricingRowHostingSecurity'),
      free: true,
      pro: true,
      custom: true,
    ),
    PricingComparisonRow(
      id: 'rowAds',
      label: s.t('pricingRowAds'),
      free: kStaticFreePlanHasAds,
      pro: kStaticProPlanHasAds,
      custom: true,
    ),
    PricingComparisonRow(
      id: 'rowDesign',
      label: s.t('pricingRowDesign'),
      free: s.t('pricingDesignFree'),
      pro: s.t('pricingDesignPro'),
      custom: s.t('pricingDesignCustom'),
    ),
    PricingComparisonRow(
      id: 'rowSupport',
      label: s.t('pricingRowSupport'),
      free: s.t('pricingSupportFree'),
      pro: s.t('pricingSupportPro'),
      custom: s.t('pricingSupportCustom'),
    ),
    ...kCustomTableFeatureKeys.map(
      (key) => PricingComparisonRow(
        id: 'customFeature.$key',
        label: s.t('pricingCustomFeature_$key'),
        free: false,
        pro: false,
        custom: true,
      ),
    ),
  ];

  final rowsById = {for (final row in baseRows) row.id: row};
  return kOrderedRowIds
      .map((id) => rowsById[id])
      .whereType<PricingComparisonRow>()
      .toList();
}

List<PricingComparisonRow> conversionHighlightRows(
  List<PricingComparisonRow> rows,
) {
  final byId = {for (final row in rows) row.id: row};
  return [
    for (final id in kConversionHighlightIds)
      if (byId[id] != null) byId[id]!,
  ];
}

/// Free vs Pro rows only — excludes Custom-only add-on rows from the table.
List<PricingComparisonRow> buildMobileComparisonRows(AppStrings s) {
  return buildPricingComparisonRows(s)
      .where((row) => !row.id.startsWith('customFeature.'))
      .toList();
}

List<String> buildPricingFreeHighlights(AppStrings s) => [
      s.t('pricingFreeHighlightForever'),
      s.t('pricingFreeHighlightNoCard'),
      s.t('pricingFreeHighlightFast'),
    ];
