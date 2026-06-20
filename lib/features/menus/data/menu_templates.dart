/// Mirrors web `templatesInfo` from ens-menu-main/src/modules/TemplateShow/data.ts
library;
import 'theme_customization_capabilities.dart';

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

const kMenuTemplates = <MenuTemplateInfo>[
  MenuTemplateInfo(
    id: 'default',
    slug: 'default',
    nameEn: 'Default Template',
    nameAr: 'القالب الافتراضي',
    descriptionEn:
        'Modern bilingual menu with hero section and smooth animations',
    descriptionAr: 'قائمة عصرية ثنائية اللغة مع قسم بطولي ورسوم متحركة سلسة',
    imagePath: '/images/temp/def.webp',
    colors: ['#0ea5e9', '#6366f1'],
  ),
  MenuTemplateInfo(
    id: 'neon',
    slug: 'neon',
    nameEn: 'Neon Template',
    nameAr: 'قالب النيون',
    descriptionEn: 'Neon menu template with a modern design',
    descriptionAr: 'قالب قائمة نيون مع تصميم عصري',
    imagePath: '/images/temp/neon.webp',
    colors: ['#14b8a6', '#06b6d4'],
    defaultColors: ['#14b8a6', '#06b6d4'],
    isNew: true,
    canEdit: true,
    capabilities: ThemeCustomizationCapabilities.full,
  ),
  MenuTemplateInfo(
    id: 'coffee',
    slug: 'coffee',
    nameEn: 'Coffee Template',
    nameAr: 'قالب القهوة',
    descriptionEn: 'Coffee menu template with a modern design',
    descriptionAr: 'قالب قائمة القهوة عصري',
    imagePath: '/images/temp/coffee.webp',
    colors: ['#f97316', '#facc15'],
  ),
  MenuTemplateInfo(
    id: 'sky',
    slug: 'sky',
    nameEn: 'Sky Template',
    nameAr: 'قالب السماء',
    descriptionEn: 'Sky menu template with a modern design and blue color',
    descriptionAr: 'قالب قائمة السماء عصري ولون أزرق',
    imagePath: '/images/temp/sky.webp',
    colors: ['#3b82f6', '#2563eb'],
    defaultColors: ['#3b82f6', '#2563eb'],
    isNew: true,
    canEdit: true,
    capabilities: ThemeCustomizationCapabilities.full,
  ),
  MenuTemplateInfo(
    id: 'emerald',
    slug: 'emerald',
    nameEn: 'Emerald Template',
    nameAr: 'قالب الزمرد',
    descriptionEn:
        'Elegant menu with burgundy and rose accents and a modern layout',
    descriptionAr: 'قائمة أنيقة بألوان عنابية ووردية وتخطيط عصري',
    imagePath: '/images/temp/emerald.webp',
    colors: ['#4c1121', '#9b2545'],
    defaultColors: ['#4c1121', '#9b2545'],
    canEdit: true,
    customizeHeroTexts: false,
    capabilities: ThemeCustomizationCapabilities.colorsAndBanner,
  ),
  MenuTemplateInfo(
    id: 'noir',
    slug: 'noir',
    nameEn: 'Noir Template',
    nameAr: 'قالب Noir',
    descriptionEn: 'Dark, minimal menu theme',
    descriptionAr: 'قائمة بأسلوب داكن وبسيط',
    imagePath: '/images/temp/noir.webp',
    colors: ['#7c3aed', '#06b6d4'],
    defaultColors: ['#7c3aed', '#06b6d4'],
    canEdit: true,
    capabilities: ThemeCustomizationCapabilities.full,
  ),
  MenuTemplateInfo(
    id: 'oceanic',
    slug: 'oceanic',
    nameEn: 'Oceanic Template',
    nameAr: 'قالب المحيط',
    descriptionEn:
        'Ocean-inspired menu with hero, bubbles, promo banner, and card grid',
    descriptionAr:
        'قائمة بطابع محيطي مع هيرو، فقاعات، بانر ترويجي، وشبكة بطاقات',
    imagePath: '/images/temp/oceanic.webp',
    colors: ['#0ea5e9', '#0891b2'],
    isNew: true,
  ),
  MenuTemplateInfo(
    id: 'pharaonic',
    slug: 'pharaonic',
    nameEn: 'Pharaonic Template',
    nameAr: 'القالب الفرعوني',
    descriptionEn:
        'Egyptian temple-inspired menu with gold accents and mobile-first UX',
    descriptionAr:
        'قائمة بطابع معبد مصري مع لمسات ذهبية وتجربة موبايل مميزة',
    imagePath: '/images/temp/pheronic.png',
    colors: ['#C9A227', '#0E7C86'],
    defaultColors: ['#C9A227', '#0E7C86'],
    isNew: true,
    canEdit: true,
    capabilities: ThemeCustomizationCapabilities.full,
  ),
  MenuTemplateInfo(
    id: 'arcane',
    slug: 'arcane',
    nameEn: 'Arcane Template',
    nameAr: 'قالب أركين',
    descriptionEn:
        'Bold red and white cafe menu with corporate styling and smooth animations',
    descriptionAr:
        'قائمة كافيه بألوان أحمر وأبيض جريئة مع تصميم احترافي ورسوم متحركة',
    imagePath: '/images/temp/arcaneTemp.png',
    colors: ['#D1282A', '#991B1B'],
    defaultColors: ['#D1282A', '#991B1B'],
    isNew: true,
    canEdit: true,
    customizeHeroTexts: false,
    capabilities: ThemeCustomizationCapabilities.colorsAndBanner,
  ),
  MenuTemplateInfo(
    id: 'music',
    slug: 'music',
    nameEn: 'Music Template',
    nameAr: 'قالب الموسيقى',
    descriptionEn:
        'Vinyl-inspired menu with mood-driven colors and a cinematic hero',
    descriptionAr:
        'قائمة بطابع موسيقي مع ألوان ديناميكية وهيرو سينمائي',
    imagePath: '/images/temp/music.png',
    colors: ['#4338CA', '#06B6D4'],
    defaultColors: ['#4338CA', '#06B6D4'],
    isNew: true,
    canEdit: true,
    customizeHeroTexts: false,
    capabilities: ThemeCustomizationCapabilities.colorsAndBanner,
  ),
  MenuTemplateInfo(
    id: 'retro',
    slug: 'retro',
    nameEn: 'Retro Coffee Template',
    nameAr: 'قالب القهوة الكلاسيكي',
    descriptionEn:
        'Warm retro cafe menu with paper textures and cozy styling',
    descriptionAr:
        'قائمة كافيه كلاسيكية دافئة مع خامات ورقية وأسلوب مريح',
    imagePath: '/images/temp/retroTemp.png',
    colors: ['#C67115', '#84623E'],
    defaultColors: ['#C67115', '#84623E'],
    isNew: true,
  ),
];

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
