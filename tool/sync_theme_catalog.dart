/// Syncs Web theme catalog JSON → Flutter asset + generated Dart.
///
/// Source of truth:
///   ../ens-menu-development/src/modules/TemplateShow/templatesInfo.catalog.json
///
/// Usage (from Mobile-app):
///   dart run tool/sync_theme_catalog.dart
///
/// After editing the Web JSON, run this script so Owner Flutter stays in parity.
import 'dart:convert';
import 'dart:io';

void main() {
  final mobileRoot = Directory.current;
  final webCatalog = File(
    '${mobileRoot.parent.path}/ens-menu-development/src/modules/TemplateShow/templatesInfo.catalog.json',
  );
  if (!webCatalog.existsSync()) {
    stderr.writeln('Missing Web catalog: ${webCatalog.path}');
    exit(1);
  }

  final raw = webCatalog.readAsStringSync();
  final decoded = jsonDecode(raw);
  if (decoded is! List) {
    stderr.writeln('Catalog must be a JSON array');
    exit(1);
  }

  final assetDir = Directory('${mobileRoot.path}/assets/theme');
  assetDir.createSync(recursive: true);
  File('${assetDir.path}/templates_info.catalog.json').writeAsStringSync(raw);
  File(
    '${mobileRoot.path}/lib/features/menus/data/templates_info.catalog.json',
  ).writeAsStringSync(raw);

  final buffer = StringBuffer()
    ..writeln('// GENERATED FILE — do not edit by hand.')
    ..writeln(
      '// Source: ens-menu-development/src/modules/TemplateShow/templatesInfo.catalog.json',
    )
    ..writeln('// Regenerate: dart run tool/sync_theme_catalog.dart')
    ..writeln()
    ..writeln('// ignore_for_file: lines_longer_than_80_chars')
    ..writeln()
    ..writeln("part of 'menu_templates.dart';")
    ..writeln()
    ..writeln('const kMenuTemplates = <MenuTemplateInfo>[');

  for (final entry in decoded) {
    if (entry is! Map) continue;
    final map = Map<String, dynamic>.from(entry);
    final id = map['id']?.toString() ?? '';
    final canEdit = map['canEdit'] == true;
    final customizeHeroTexts = map['customizeHeroTexts'] != false;
    final caps = !canEdit
        ? 'ThemeCustomizationCapabilities.none'
        : (!customizeHeroTexts
            ? 'ThemeCustomizationCapabilities.colorsOnly'
            : 'ThemeCustomizationCapabilities.full');

    buffer
      ..writeln('  MenuTemplateInfo(')
      ..writeln("    id: ${_dartString(id)},")
      ..writeln("    slug: ${_dartString(map['slug']?.toString() ?? id)},")
      ..writeln("    nameEn: ${_dartString(map['name']?.toString() ?? '')},")
      ..writeln("    nameAr: ${_dartString(map['nameAr']?.toString() ?? '')},")
      ..writeln(
        "    descriptionEn: ${_dartString(map['description']?.toString() ?? '')},",
      )
      ..writeln(
        "    descriptionAr: ${_dartString(map['descriptionAr']?.toString() ?? '')},",
      )
      ..writeln(
        "    imagePath: ${_dartString(map['image']?.toString() ?? '')},",
      )
      ..writeln('    colors: ${_dartStringList(map['colors'])},');

    if (map['defaultColors'] is List) {
      buffer.writeln(
        '    defaultColors: ${_dartStringList(map['defaultColors'])},',
      );
    }

    buffer
      ..writeln('    isNew: ${map['isNew'] == true},')
      ..writeln('    canEdit: $canEdit,')
      ..writeln('    isFree: ${map['isFree'] == true},')
      ..writeln('    customizeHeroTexts: $customizeHeroTexts,')
      ..writeln('    capabilities: $caps,')
      ..writeln(
        '    hidePreviewImage: ${map['hidePreviewImage'] == true},',
      )
      ..writeln(
        '    isUnderConstruction: ${map['isUnderConstruction'] == true},',
      )
      ..writeln(
        '    showInPickerOnlyWhenThemeMatches: ${map['showInPickerOnlyWhenThemeMatches'] == true},',
      )
      ..writeln('  ),');
  }

  buffer.writeln('];');
  buffer.writeln();

  final out = File(
    '${mobileRoot.path}/lib/features/menus/data/menu_templates_catalog.g.dart',
  );
  out.writeAsStringSync(buffer.toString());

  final ids = decoded
      .whereType<Map>()
      .map((e) => e['id']?.toString())
      .whereType<String>()
      .toList();
  stdout.writeln('Synced ${ids.length} themes: ${ids.join(', ')}');
  stdout.writeln('Wrote ${out.path}');
}

String _dartString(String value) {
  final escaped = value
      .replaceAll(r'\', r'\\')
      .replaceAll("'", r"\'")
      .replaceAll('\n', r'\n')
      .replaceAll('\r', '');
  return "'$escaped'";
}

String _dartStringList(Object? raw) {
  if (raw is! List) return 'const <String>[]';
  final items = raw.map((e) => _dartString(e.toString())).join(', ');
  return '[$items]';
}
