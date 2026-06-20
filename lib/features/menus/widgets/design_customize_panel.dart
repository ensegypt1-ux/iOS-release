import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/utils/english_field_validation.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/catalog_responsive.dart';
import '../../../theme/app_theme.dart';
import '../data/menu_templates.dart';
import 'design_color_utils.dart';
import 'design_hex_color_field.dart';

/// Default hero copy — mirrors web `INITIAL_TEXTS` in TemplateDesignCustomizePanel.
abstract final class DesignInitialTexts {
  static const badgeTextAr = 'عرض خاص / Special Offer';
  static const badgeTextEn = 'Special Offer / عرض خاص';
  static const heroTitleAr =
      'استكشف قائمتنا الذكية بتصميم يناسب هوية مطعمك';
  static const heroTitleEn =
      'Discover your smart menu with a design that fits your brand';
  static const heroSubtitleAr =
      'يمكنك تعديل هذه النصوص لتظهر لعملائك في صفحة المنيو.';
  static const heroSubtitleEn =
      'You can adjust these texts to appear for your customers on the menu page.';
}

class DesignCustomizePanel extends StatefulWidget {
  const DesignCustomizePanel({
    super.key,
    required this.template,
    required this.locale,
    required this.menuNameAr,
    required this.menuNameEn,
    required this.initialPrimary,
    required this.initialSecondary,
    required this.initialHeroTitleAr,
    required this.initialHeroTitleEn,
    required this.initialHeroSubtitleAr,
    required this.initialHeroSubtitleEn,
    this.readOnly = false,
    this.saveLoading = false,
    this.onFieldChanged,
    this.onSave,
  });

  final MenuTemplateInfo template;
  final String locale;
  final String menuNameAr;
  final String menuNameEn;
  final String initialPrimary;
  final String initialSecondary;
  final String initialHeroTitleAr;
  final String initialHeroTitleEn;
  final String initialHeroSubtitleAr;
  final String initialHeroSubtitleEn;
  final bool readOnly;
  final bool saveLoading;
  final VoidCallback? onFieldChanged;
  final VoidCallback? onSave;

  @override
  DesignCustomizePanelState createState() => DesignCustomizePanelState();
}

class DesignCustomizePanelState extends State<DesignCustomizePanel> {
  late String _selectedPaletteId;
  late List<String> _customColors;
  late final TextEditingController _primaryColor;
  late final TextEditingController _secondaryColor;
  late final TextEditingController _heroTitleAr;
  late final TextEditingController _heroTitleEn;
  late final TextEditingController _heroSubtitleAr;
  late final TextEditingController _heroSubtitleEn;
  final _colorFormKey = GlobalKey<FormState>();

  bool get _isRtl => widget.locale == 'ar';
  bool get _showHeroTexts => widget.template.capabilities.heroTexts;
  bool get _showColors => widget.template.capabilities.colors;

  List<DesignColorPalette> get _palettes =>
      readyPalettesFor(widget.template);

  @override
  void initState() {
    super.initState();
    final primary = formatStoredColorToHex(widget.initialPrimary);
    final secondary = formatStoredColorToHex(widget.initialSecondary);
    _customColors = [primary, secondary];
    _primaryColor = TextEditingController(text: primary);
    _secondaryColor = TextEditingController(text: secondary);
    _heroTitleAr = TextEditingController(
      text: widget.initialHeroTitleAr.isNotEmpty
          ? widget.initialHeroTitleAr
          : DesignInitialTexts.heroTitleAr,
    );
    _heroTitleEn = TextEditingController(
      text: widget.initialHeroTitleEn.isNotEmpty
          ? widget.initialHeroTitleEn
          : DesignInitialTexts.heroTitleEn,
    );
    _heroSubtitleAr = TextEditingController(
      text: widget.initialHeroSubtitleAr.isNotEmpty
          ? widget.initialHeroSubtitleAr
          : DesignInitialTexts.heroSubtitleAr,
    );
    _heroSubtitleEn = TextEditingController(
      text: widget.initialHeroSubtitleEn.isNotEmpty
          ? widget.initialHeroSubtitleEn
          : DesignInitialTexts.heroSubtitleEn,
    );
    _selectedPaletteId = _resolvePaletteId(primary, secondary);
  }

  @override
  void dispose() {
    _primaryColor.dispose();
    _secondaryColor.dispose();
    _heroTitleAr.dispose();
    _heroTitleEn.dispose();
    _heroSubtitleAr.dispose();
    _heroSubtitleEn.dispose();
    super.dispose();
  }

  String _resolvePaletteId(String primary, String secondary) {
    for (final palette in _palettes) {
      if (palette.colors.length >= 2 &&
          formatStoredColorToHex(palette.colors[0]).toUpperCase() ==
              primary.toUpperCase() &&
          formatStoredColorToHex(palette.colors[1]).toUpperCase() ==
              secondary.toUpperCase()) {
        return palette.id;
      }
    }
    return 'custom';
  }

  List<String> get _activeColors {
    if (_selectedPaletteId == 'custom') return _customColors;
    final palette = _palettes.firstWhere(
      (p) => p.id == _selectedPaletteId,
      orElse: () => _palettes.first,
    );
    return palette.colors;
  }

  String get _gradientStart => _activeColors.first;
  String get _gradientEnd =>
      _activeColors.length > 1 ? _activeColors[1] : _activeColors.first;

  List<String> get _displayColors => _selectedPaletteId == 'custom'
      ? _customColors
      : (_palettes
              .firstWhere(
                (p) => p.id == _selectedPaletteId,
                orElse: () => _palettes.first,
              )
              .colors)
          .take(2)
          .toList();

  void _selectPalette(DesignColorPalette palette) {
    if (widget.readOnly) return;
    setState(() {
      _selectedPaletteId = palette.id;
      _customColors = palette.colors
          .map((c) => formatStoredColorToHex(c))
          .toList(growable: false);
      if (_customColors.length < 2) {
        _customColors = [_customColors.first, _customColors.first];
      }
      _primaryColor.text = _customColors[0];
      _secondaryColor.text = _customColors[1];
    });
    _notifyFieldChanged();
  }

  void _enableCustomPalette() {
    if (widget.readOnly) return;
    setState(() => _selectedPaletteId = 'custom');
    _notifyFieldChanged();
  }

  void _syncCustomColor(int index, String value) {
    final normalized = formatStoredColorToHex(value, fallback: '');
    setState(() {
      _customColors[index] = normalized;
      if (index == 0) {
        _primaryColor.text = normalized;
      } else {
        _secondaryColor.text = normalized;
      }
      _selectedPaletteId = 'custom';
    });
    _notifyFieldChanged();
  }

  bool hasInvalidColors() {
    if (!_showColors || _selectedPaletteId != 'custom') return false;
    return !isValidHexColor(_primaryColor.text) ||
        !isValidHexColor(_secondaryColor.text);
  }

  bool validateColors() {
    if (!_showColors || _selectedPaletteId != 'custom') return true;
    return _colorFormKey.currentState?.validate() ?? true;
  }

  bool hasInvalidEnglishContent() {
    if (!_showHeroTexts) return false;
    return hasInvalidEnglishFieldValues([
      _heroTitleEn.text,
      _heroSubtitleEn.text,
    ]);
  }

  void _notifyFieldChanged() => widget.onFieldChanged?.call();

  Map<String, dynamic> buildSavePayload() {
    final payload = <String, dynamic>{
      'primaryColor': formatStoredColorToHex(_gradientStart),
      'secondaryColor': formatStoredColorToHex(_gradientEnd),
      'backgroundColor': '#ffffff',
      'textColor': '#0f172a',
    };
    if (_showHeroTexts) {
      payload.addAll({
        'heroTitleAr': _heroTitleAr.text.trim(),
        'heroTitleEn': _heroTitleEn.text.trim(),
        'heroSubtitleAr': _heroSubtitleAr.text.trim(),
        'heroSubtitleEn': _heroSubtitleEn.text.trim(),
      });
    }
    return payload;
  }

  void resetCustomization() {
    if (widget.readOnly) return;
    final base = widget.template.paletteColors
        .map((c) => formatStoredColorToHex(c))
        .toList();
    setState(() {
      _selectedPaletteId = _palettes.first.id;
      _customColors = base.length >= 2
          ? [base[0], base[1]]
          : [base.first, base.first];
      _primaryColor.text = _customColors[0];
      _secondaryColor.text = _customColors[1];
      if (_showHeroTexts) {
        _heroTitleAr.text = DesignInitialTexts.heroTitleAr;
        _heroTitleEn.text = DesignInitialTexts.heroTitleEn;
        _heroSubtitleAr.text = DesignInitialTexts.heroSubtitleAr;
        _heroSubtitleEn.text = DesignInitialTexts.heroSubtitleEn;
      }
    });
    _notifyFieldChanged();
  }

  String get _menuDisplayName {
    final menuName = _isRtl ? widget.menuNameAr : widget.menuNameEn;
    if (menuName.isNotEmpty) return menuName;
    return widget.template.localizedName(widget.locale);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(widget.locale);
    final blockGap = designCustomizeBlockGap(context);
    final stackedPreviewMax = designCustomizeStackedPreviewMaxWidth(context);
    final sectionGap = designCustomizeSectionGap(context);

    return LayoutBuilder(
      key: const Key('design_customize_layout'),
      builder: (context, constraints) {
        final contentWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : designCustomizeMaxWidth(context);
        final useSideBySide = designCustomizeUseSideBySide(contentWidth);

        final preview = _LivePreviewCard(
          locale: widget.locale,
          menuName: _menuDisplayName,
          showHeroTexts: _showHeroTexts,
          gradientStart: _gradientStart,
          gradientEnd: _gradientEnd,
          displayColors: _displayColors,
          heroTitleAr: _heroTitleAr.text,
          heroTitleEn: _heroTitleEn.text,
          heroSubtitleAr: _heroSubtitleAr.text,
          heroSubtitleEn: _heroSubtitleEn.text,
          footerNote: _showHeroTexts
              ? s.t('designPreviewFooterNote')
              : s.t('designPreviewFooterNoteColorsOnly'),
        );

        final controls = _ControlsColumn(
          s: s,
          locale: widget.locale,
          isRtl: _isRtl,
          readOnly: widget.readOnly,
          saveLoading: widget.saveLoading,
          showColors: _showColors,
          showHeroTexts: _showHeroTexts,
          palettes: _palettes,
          selectedPaletteId: _selectedPaletteId,
          customColors: _customColors,
          primaryController: _primaryColor,
          secondaryController: _secondaryColor,
          heroTitleAr: _heroTitleAr,
          heroTitleEn: _heroTitleEn,
          heroSubtitleAr: _heroSubtitleAr,
          heroSubtitleEn: _heroSubtitleEn,
          colorFormKey: _colorFormKey,
          onSelectPalette: _selectPalette,
          onEnableCustomPalette: _enableCustomPalette,
          onCustomColorChanged: _syncCustomColor,
          onFieldChanged: () {
            setState(() {});
            _notifyFieldChanged();
          },
          onReset: resetCustomization,
          onSave: widget.onSave,
          footerNote: _showHeroTexts
              ? s.t('designPreviewFooterNote')
              : s.t('designPreviewFooterNoteColorsOnly'),
          compactControls: useSideBySide,
          sectionGap: sectionGap,
        );

        final previewWidget = stackedPreviewMax == double.infinity
            ? preview
            : Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: stackedPreviewMax),
                  child: preview,
                ),
              );

        if (useSideBySide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: kDesignCustomizePreviewWidth,
                child: preview,
              ),
              SizedBox(width: kDesignCustomizeColumnGap),
              Expanded(child: controls),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            controls,
            SizedBox(height: blockGap),
            previewWidget,
          ],
        );
      },
    );
  }
}

class _ControlsColumn extends StatelessWidget {
  const _ControlsColumn({
    required this.s,
    required this.locale,
    required this.isRtl,
    required this.readOnly,
    required this.saveLoading,
    required this.showColors,
    required this.showHeroTexts,
    required this.palettes,
    required this.selectedPaletteId,
    required this.customColors,
    required this.primaryController,
    required this.secondaryController,
    required this.heroTitleAr,
    required this.heroTitleEn,
    required this.heroSubtitleAr,
    required this.heroSubtitleEn,
    required this.colorFormKey,
    required this.onSelectPalette,
    required this.onEnableCustomPalette,
    required this.onCustomColorChanged,
    required this.onFieldChanged,
    required this.onReset,
    required this.onSave,
    required this.footerNote,
    this.compactControls = false,
    this.sectionGap = 16,
  });

  final AppStrings s;
  final String locale;
  final bool isRtl;
  final bool readOnly;
  final bool saveLoading;
  final bool showColors;
  final bool showHeroTexts;
  final List<DesignColorPalette> palettes;
  final String selectedPaletteId;
  final List<String> customColors;
  final TextEditingController primaryController;
  final TextEditingController secondaryController;
  final TextEditingController heroTitleAr;
  final TextEditingController heroTitleEn;
  final TextEditingController heroSubtitleAr;
  final TextEditingController heroSubtitleEn;
  final GlobalKey<FormState> colorFormKey;
  final ValueChanged<DesignColorPalette> onSelectPalette;
  final VoidCallback onEnableCustomPalette;
  final void Function(int index, String value) onCustomColorChanged;
  final VoidCallback onFieldChanged;
  final VoidCallback onReset;
  final VoidCallback? onSave;
  final String footerNote;
  final bool compactControls;
  final double sectionGap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showColors) ...[
          _DesignSectionCard(
            pillLabel: s.t('designReadyColorsPill'),
            pillColor: const Color(0xFF0EA5E9),
            pillBackground: const Color(0xFFE0F2FE),
            title: s.t('designReadyColorsTitle'),
            description: s.t('designReadyColorsDescription'),
            isRtl: isRtl,
            child: _PaletteGrid(
              palettes: palettes,
              customColors: customColors,
              selectedPaletteId: selectedPaletteId,
              compact: compactControls,
              labelFor: s.t,
              inUseLabel: s.t('designReadyColorsInUse'),
              customLabel: s.t('paletteCustom'),
              customSubtitle: s.t('designCustomColorsPill'),
              readOnly: readOnly,
              onSelectPalette: onSelectPalette,
              onEnableCustomPalette: onEnableCustomPalette,
            ),
          ),
          if (selectedPaletteId == 'custom' && !readOnly) ...[
            SizedBox(height: sectionGap),
            _DesignSectionCard(
              pillLabel: s.t('designCustomColorsPill'),
              pillColor: const Color(0xFF059669),
              pillBackground: const Color(0xFFD1FAE5),
              title: s.t('designCustomColorsTitle'),
              description: s.t('designCustomColorsDescription'),
              isRtl: isRtl,
              child: Form(
                key: colorFormKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: compactControls
                    ? Column(
                        children: [
                          _CustomColorTile(
                            label: s.t('primaryColor'),
                            controller: primaryController,
                            invalidMessage: s.t('invalidHexColor'),
                            readOnly: readOnly,
                            stacked: true,
                            onChanged: (v) => onCustomColorChanged(0, v),
                          ),
                          const SizedBox(height: 12),
                          _CustomColorTile(
                            label: s.t('designAccentColor'),
                            controller: secondaryController,
                            invalidMessage: s.t('invalidHexColor'),
                            readOnly: readOnly,
                            stacked: true,
                            onChanged: (v) => onCustomColorChanged(1, v),
                          ),
                        ],
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          final stacked = constraints.maxWidth < 520;
                          if (stacked) {
                            return Column(
                              children: [
                                _CustomColorTile(
                                  label: s.t('primaryColor'),
                                  controller: primaryController,
                                  invalidMessage: s.t('invalidHexColor'),
                                  readOnly: readOnly,
                                  stacked: true,
                                  onChanged: (v) => onCustomColorChanged(0, v),
                                ),
                                const SizedBox(height: 12),
                                _CustomColorTile(
                                  label: s.t('designAccentColor'),
                                  controller: secondaryController,
                                  invalidMessage: s.t('invalidHexColor'),
                                  readOnly: readOnly,
                                  stacked: true,
                                  onChanged: (v) => onCustomColorChanged(1, v),
                                ),
                              ],
                            );
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _CustomColorTile(
                                  label: s.t('primaryColor'),
                                  controller: primaryController,
                                  invalidMessage: s.t('invalidHexColor'),
                                  readOnly: readOnly,
                                  onChanged: (v) =>
                                      onCustomColorChanged(0, v),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _CustomColorTile(
                                  label: s.t('designAccentColor'),
                                  controller: secondaryController,
                                  invalidMessage: s.t('invalidHexColor'),
                                  readOnly: readOnly,
                                  onChanged: (v) =>
                                      onCustomColorChanged(1, v),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
              ),
            ),
          ],
        ],
        if (showHeroTexts) ...[
          SizedBox(height: sectionGap),
          _DesignSectionCard(
            pillLabel: s.t('designTextsPill'),
            pillColor: AppColors.accentPurple,
            pillBackground: AppColors.softPurple,
            title: s.t('designTextsTitle'),
            description: s.t('designTextsDescription'),
            isRtl: isRtl,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final twoColumns =
                    !compactControls && constraints.maxWidth >= 520;
                if (twoColumns) {
                  return Column(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _HeroTextCard(
                              label: s.t('heroTitleAr'),
                              helper: s.t('designTextsHelperShortAr'),
                              controller: heroTitleAr,
                              readOnly: readOnly,
                              tint: const Color(0xFFECFDF5),
                              maxLines: 2,
                              onChanged: onFieldChanged,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _HeroTextCard(
                              label: s.t('heroTitleEn'),
                              helper: s.t('designTextsHelperShortEn'),
                              controller: heroTitleEn,
                              readOnly: readOnly,
                              tint: const Color(0xFFEFF6FF),
                              maxLines: 2,
                              englishOnly: true,
                              englishInvalidMessage:
                                  s.t('englishFieldInvalid'),
                              onChanged: onFieldChanged,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _HeroTextCard(
                              label: s.t('heroSubtitleAr'),
                              controller: heroSubtitleAr,
                              readOnly: readOnly,
                              tint: const Color(0xFFECFDF5)
                                  .withValues(alpha: 0.6),
                              maxLines: 3,
                              onChanged: onFieldChanged,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _HeroTextCard(
                              label: s.t('heroSubtitleEn'),
                              controller: heroSubtitleEn,
                              readOnly: readOnly,
                              tint: const Color(0xFFEFF6FF)
                                  .withValues(alpha: 0.6),
                              maxLines: 3,
                              englishOnly: true,
                              englishInvalidMessage:
                                  s.t('englishFieldInvalid'),
                              onChanged: onFieldChanged,
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                }
                return Column(
                  children: [
                    _HeroTextCard(
                      label: s.t('heroTitleAr'),
                      helper: s.t('designTextsHelperShortAr'),
                      controller: heroTitleAr,
                      readOnly: readOnly,
                      tint: const Color(0xFFECFDF5),
                      maxLines: 2,
                      onChanged: onFieldChanged,
                    ),
                    const SizedBox(height: 10),
                    _HeroTextCard(
                      label: s.t('heroTitleEn'),
                      helper: s.t('designTextsHelperShortEn'),
                      controller: heroTitleEn,
                      readOnly: readOnly,
                      tint: const Color(0xFFEFF6FF),
                      maxLines: 2,
                      englishOnly: true,
                      englishInvalidMessage: s.t('englishFieldInvalid'),
                      onChanged: onFieldChanged,
                    ),
                    const SizedBox(height: 10),
                    _HeroTextCard(
                      label: s.t('heroSubtitleAr'),
                      controller: heroSubtitleAr,
                      readOnly: readOnly,
                      tint: const Color(0xFFECFDF5).withValues(alpha: 0.6),
                      maxLines: 3,
                      onChanged: onFieldChanged,
                    ),
                    const SizedBox(height: 10),
                    _HeroTextCard(
                      label: s.t('heroSubtitleEn'),
                      controller: heroSubtitleEn,
                      readOnly: readOnly,
                      tint: const Color(0xFFEFF6FF).withValues(alpha: 0.6),
                      maxLines: 3,
                      englishOnly: true,
                      englishInvalidMessage: s.t('englishFieldInvalid'),
                      onChanged: onFieldChanged,
                    ),
                  ],
                );
              },
            ),
          ),
        ],
        if (!readOnly) ...[
          const SizedBox(height: 20),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: onReset,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFDC2626),
                  side: const BorderSide(color: Color(0xFFFECACA)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                child: Text(s.t('designReset')),
              ),
              FilledButton.icon(
                onPressed: saveLoading ? null : onSave,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                icon: saveLoading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_outlined, size: 18),
                label: Text(s.t('designSaveCustomization')),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            footerNote,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
              height: 1.35,
            ),
            textAlign: isRtl ? TextAlign.right : TextAlign.left,
          ),
        ],
      ],
    );
  }
}

class _LivePreviewCard extends StatelessWidget {
  const _LivePreviewCard({
    required this.locale,
    required this.menuName,
    required this.showHeroTexts,
    required this.gradientStart,
    required this.gradientEnd,
    required this.displayColors,
    required this.heroTitleAr,
    required this.heroTitleEn,
    required this.heroSubtitleAr,
    required this.heroSubtitleEn,
    required this.footerNote,
  });

  final String locale;
  final String menuName;
  final bool showHeroTexts;
  final String gradientStart;
  final String gradientEnd;
  final List<String> displayColors;
  final String heroTitleAr;
  final String heroTitleEn;
  final String heroSubtitleAr;
  final String heroSubtitleEn;
  final String footerNote;

  bool get _isRtl => locale == 'ar';

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(locale);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Column(
                  crossAxisAlignment:
                      _isRtl ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.t('designLivePreview'),
                      style: const TextStyle(
                        fontSize: 11,
                        letterSpacing: 0.6,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSubtle,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      menuName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: gradientFromHex([gradientStart, gradientEnd]),
                        boxShadow: [
                          BoxShadow(
                            color: parseHexColor(gradientStart)
                                    ?.withValues(alpha: 0.3) ??
                                AppColors.primary.withValues(alpha: 0.2),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: showHeroTexts
                          ? Column(
                              crossAxisAlignment: _isRtl
                                  ? CrossAxisAlignment.end
                                  : CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.auto_awesome,
                                        size: 12,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        _isRtl
                                            ? DesignInitialTexts.badgeTextAr
                                            : DesignInitialTexts.badgeTextEn,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  _isRtl ? heroTitleAr : heroTitleEn,
                                  textAlign: _isRtl
                                      ? TextAlign.right
                                      : TextAlign.left,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    height: 1.25,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _isRtl ? heroSubtitleAr : heroSubtitleEn,
                                  textAlign: _isRtl
                                      ? TextAlign.right
                                      : TextAlign.left,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.85),
                                    fontSize: 11,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: _isRtl
                                  ? CrossAxisAlignment.end
                                  : CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    s.t('designPreviewColorOnlyBadge'),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  menuName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  s.t('designPreviewColorOnlyCaption'),
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.85),
                                    fontSize: 11,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.pageBackground.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  gradient: gradientFromHex(
                                    [gradientStart, gradientEnd],
                                  ),
                                  border: Border.all(color: AppColors.border),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: _isRtl
                                      ? CrossAxisAlignment.end
                                      : CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.t('designPreviewCurrentColorsTitle'),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      s.t(
                                        'designPreviewCurrentColorsDescription',
                                      ),
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: AppColors.textSecondary,
                                        height: 1.3,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              for (var i = 0; i < displayColors.take(2).length; i++) ...[
                                if (i > 0) const SizedBox(width: 8),
                                Expanded(
                                  child: Container(
                                    height: 32,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.background,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            displayColors[i],
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 10,
                                              fontFamily: 'monospace',
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          width: 14,
                                          height: 14,
                                          decoration: BoxDecoration(
                                            color: parseHexColor(
                                              displayColors[i],
                                            ),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: AppColors.border,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          footerNote,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textSecondary,
            height: 1.35,
          ),
          textAlign: _isRtl ? TextAlign.right : TextAlign.left,
        ),
      ],
    );
  }
}

class _DesignSectionCard extends StatelessWidget {
  const _DesignSectionCard({
    required this.pillLabel,
    required this.pillColor,
    required this.pillBackground,
    required this.title,
    required this.description,
    required this.isRtl,
    required this.child,
  });

  final String pillLabel;
  final Color pillColor;
  final Color pillBackground;
  final String title;
  final String description;
  final bool isRtl;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment:
            isRtl ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: pillBackground,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              pillLabel,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: pillColor,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
            textAlign: isRtl ? TextAlign.right : TextAlign.left,
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
              height: 1.35,
            ),
            textAlign: isRtl ? TextAlign.right : TextAlign.left,
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _PaletteGrid extends StatelessWidget {
  const _PaletteGrid({
    required this.palettes,
    required this.customColors,
    required this.selectedPaletteId,
    required this.compact,
    required this.labelFor,
    required this.inUseLabel,
    required this.customLabel,
    required this.customSubtitle,
    required this.readOnly,
    required this.onSelectPalette,
    required this.onEnableCustomPalette,
  });

  final List<DesignColorPalette> palettes;
  final List<String> customColors;
  final String selectedPaletteId;
  final bool compact;
  final String Function(String) labelFor;
  final String inUseLabel;
  final String customLabel;
  final String customSubtitle;
  final bool readOnly;
  final ValueChanged<DesignColorPalette> onSelectPalette;
  final VoidCallback onEnableCustomPalette;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = 10.0;
        final columns = compact
            ? (constraints.maxWidth < 340 ? 1 : 2)
            : (constraints.maxWidth >= 720
                ? 3
                : constraints.maxWidth >= 360
                    ? 2
                    : 1);
        final itemWidth = ((constraints.maxWidth - gap * (columns - 1)) /
                columns)
            .floorToDouble();

        final children = <Widget>[
          for (final palette in palettes)
            SizedBox(
              width: itemWidth,
              child: _PaletteCard(
                label: labelFor(palette.labelKey),
                colors: palette.colors,
                isActive: palette.id == selectedPaletteId,
                inUseLabel: inUseLabel,
                onTap: readOnly ? null : () => onSelectPalette(palette),
              ),
            ),
          SizedBox(
            width: itemWidth,
            child: _CustomPaletteCard(
              label: customLabel,
              colors: customColors,
              isActive: selectedPaletteId == 'custom',
              subtitle: customSubtitle,
              onTap: readOnly ? null : onEnableCustomPalette,
            ),
          ),
        ];

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: children,
        );
      },
    );
  }
}

class _PaletteCard extends StatelessWidget {
  const _PaletteCard({
    required this.label,
    required this.colors,
    required this.isActive,
    required this.inUseLabel,
    required this.onTap,
  });

  final String label;
  final List<String> colors;
  final bool isActive;
  final String inUseLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isActive
          ? AppColors.primary.withValues(alpha: 0.06)
          : AppColors.pageBackground.withValues(alpha: 0.7),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isActive ? AppColors.primary : AppColors.border,
              width: isActive ? 1.5 : 1,
            ),
          ),
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        for (final color in colors.take(2))
                          Container(
                            width: 22,
                            height: 22,
                            margin: const EdgeInsetsDirectional.only(end: 5),
                            decoration: BoxDecoration(
                              color: parseHexColor(color),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.black.withValues(alpha: 0.08),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (isActive) ...[
                const SizedBox(width: 6),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      inUseLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CustomPaletteCard extends StatelessWidget {
  const _CustomPaletteCard({
    required this.label,
    required this.colors,
    required this.isActive,
    required this.subtitle,
    required this.onTap,
  });

  final String label;
  final List<String> colors;
  final bool isActive;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isActive
          ? AppColors.primary.withValues(alpha: 0.06)
          : AppColors.pageBackground.withValues(alpha: 0.5),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isActive ? AppColors.primary : AppColors.border,
              width: isActive ? 1.5 : 1,
            ),
          ),
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.add,
                      size: 12,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  for (final color in colors.where((c) => c.isNotEmpty).take(2))
                    Container(
                      width: 22,
                      height: 22,
                      margin: const EdgeInsetsDirectional.only(end: 5),
                      decoration: BoxDecoration(
                        color: parseHexColor(color),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.black.withValues(alpha: 0.08),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.textSecondary,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CustomColorTile extends StatelessWidget {
  const _CustomColorTile({
    required this.label,
    required this.controller,
    required this.invalidMessage,
    required this.readOnly,
    required this.onChanged,
    this.stacked = false,
  });

  final String label;
  final TextEditingController controller;
  final String invalidMessage;
  final bool readOnly;
  final ValueChanged<String> onChanged;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final swatch = parseHexColor(controller.text);
    final field = DesignHexColorField(
      label: label,
      controller: controller,
      invalidMessage: invalidMessage,
      readOnly: readOnly,
      onChanged: onChanged,
    );

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.pageBackground.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: swatch ?? AppColors.pageBackground,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: field),
                  ],
                ),
              ],
            )
          : Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: swatch ?? AppColors.pageBackground,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(child: field),
              ],
            ),
    );
  }
}

class _HeroTextCard extends StatelessWidget {
  const _HeroTextCard({
    required this.label,
    required this.controller,
    required this.readOnly,
    required this.tint,
    required this.onChanged,
    this.helper,
    this.maxLines = 2,
    this.englishOnly = false,
    this.englishInvalidMessage,
  });

  final String label;
  final TextEditingController controller;
  final bool readOnly;
  final Color tint;
  final VoidCallback onChanged;
  final String? helper;
  final int maxLines;
  final bool englishOnly;
  final String? englishInvalidMessage;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextFormField(
            label: label,
            controller: controller,
            readOnly: readOnly,
            maxLines: maxLines,
            englishOnly: englishOnly,
            englishInvalidMessage: englishInvalidMessage,
            onChanged: (_) => onChanged(),
          ),
          if (helper != null) ...[
            const SizedBox(height: 4),
            Text(
              helper!,
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
