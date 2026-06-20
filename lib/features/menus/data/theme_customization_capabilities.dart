/// Declares which parts of the design studio a menu template supports.
class ThemeCustomizationCapabilities {
  const ThemeCustomizationCapabilities({
    this.colors = false,
    this.heroTexts = false,
    this.banner = false,
  });

  final bool colors;
  final bool heroTexts;
  final bool banner;

  static const none = ThemeCustomizationCapabilities();

  static const colorsOnly = ThemeCustomizationCapabilities(colors: true);

  static const colorsAndHero = ThemeCustomizationCapabilities(
    colors: true,
    heroTexts: true,
  );

  static const colorsAndBanner = ThemeCustomizationCapabilities(
    colors: true,
    banner: true,
  );

  static const full = ThemeCustomizationCapabilities(
    colors: true,
    heroTexts: true,
    banner: true,
  );
}
