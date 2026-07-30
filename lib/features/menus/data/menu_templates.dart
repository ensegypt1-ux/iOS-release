/// Picker list mirrors Web `templatesInfo` via shared catalog JSON.
///
/// **Source of truth (edit here first):**
/// `ens-menu-development/src/modules/TemplateShow/templatesInfo.catalog.json`
///
/// Sync into Flutter (catalog copy + generated Dart):
/// ```bash
/// dart run tool/sync_theme_catalog.dart
/// ```
library;

import 'theme_customization_capabilities.dart';

part 'menu_templates_catalog.g.dart';

const kTemplateAssetHost = 'https://ensmenu.com';

class MenuTemplateInfo {
  const MenuTemplateInfo({
    required this.id,
    required this.slug,
    required this.nameEn,
    required this.nameAr,
    required this.descriptionEn,
    required this.descriptionAr,
    required this.imagePath,
    required this.colors,
    this.defaultColors,
    this.isNew = false,
    this.canEdit = false,
    this.isFree = false,
    this.customizeHeroTexts = true,
    this.capabilities = ThemeCustomizationCapabilities.none,
    this.hidePreviewImage = false,
    this.isUnderConstruction = false,
    this.showInPickerOnlyWhenThemeMatches = false,
  });

  final String id;
  final String slug;
  final String nameEn;
  final String nameAr;
  final String descriptionEn;
  final String descriptionAr;
  final String imagePath;
  final List<String> colors;
  final List<String>? defaultColors;
  final bool isNew;
  final bool canEdit;
  final bool isFree;
  final bool customizeHeroTexts;
  final ThemeCustomizationCapabilities capabilities;
  final bool hidePreviewImage;
  final bool isUnderConstruction;
  final bool showInPickerOnlyWhenThemeMatches;

  String get imageUrl => '$kTemplateAssetHost$imagePath';

  String localizedName(String locale) => locale == 'ar' ? nameAr : nameEn;

  String localizedDescription(String locale) =>
      locale == 'ar' ? descriptionAr : descriptionEn;

  List<String> get paletteColors =>
      (defaultColors != null && defaultColors!.isNotEmpty)
      ? defaultColors!
      : colors;
}

/// Maps Web `canEdit` / `customizeHeroTexts` into design-studio capabilities.
ThemeCustomizationCapabilities capabilitiesForTemplate({
  required bool canEdit,
  bool customizeHeroTexts = true,
}) {
  if (!canEdit) return ThemeCustomizationCapabilities.none;
  if (!customizeHeroTexts) return ThemeCustomizationCapabilities.colorsOnly;
  return ThemeCustomizationCapabilities.full;
}

MenuTemplateInfo templateForTheme(String? theme) {
  final id = (theme == null || theme.trim().isEmpty) ? 'default' : theme.trim();
  for (final template in kMenuTemplates) {
    if (template.id == id) return template;
  }
  return kMenuTemplates.first;
}

List<MenuTemplateInfo> templatesForMenu(String? currentTheme) {
  return kMenuTemplates.where((template) {
    if (template.showInPickerOnlyWhenThemeMatches) {
      return currentTheme == template.id;
    }
    return true;
  }).toList();
}

/// Ready palettes — mirrors web TemplateDesignCustomizePanel.
class DesignColorPalette {
  const DesignColorPalette({
    required this.id,
    required this.labelKey,
    required this.colors,
  });

  final String id;
  final String labelKey;
  final List<String> colors;
}

List<DesignColorPalette> readyPalettesFor(MenuTemplateInfo template) {
  final initial = template.paletteColors;
  final base = initial.length >= 2
      ? [initial[0], initial[1]]
      : [initial.first, initial.first];
  return [
    DesignColorPalette(id: 'primary', labelKey: 'paletteDefault', colors: base),
    const DesignColorPalette(
      id: 'warm',
      labelKey: 'paletteWarm',
      colors: ['#f97316', '#facc15'],
    ),
    const DesignColorPalette(
      id: 'fresh',
      labelKey: 'paletteFresh',
      colors: ['#22c55e', '#0ea5e9'],
    ),
    const DesignColorPalette(
      id: 'elegant',
      labelKey: 'paletteElegant',
      colors: ['#4f46e5', '#a855f7'],
    ),
  ];
}
