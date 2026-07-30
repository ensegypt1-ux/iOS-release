/// Parsed Flutter-style app version: `versionName` + optional `buildNumber`
/// (e.g. `1.0.0+4`). Used for Owner update checks only.
class FlutterAppVersion {
  const FlutterAppVersion({
    required this.nameParts,
    required this.buildNumber,
  });

  /// Numeric segments of the version name (major.minor.patch…).
  final List<int> nameParts;

  /// Flutter / Android `versionCode`-style build. Missing or invalid → `0`.
  final int buildNumber;

  /// Parses gateway or combined strings such as `1.0.0+4` or `1.0.0`.
  ///
  /// - Build after `+` is used when present.
  /// - Pre-release suffix after `-` on the name is stripped (`1.0.0-beta+2` → name `1.0.0`, build `2`).
  /// - Missing / non-numeric build → `0`.
  factory FlutterAppVersion.parse(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return const FlutterAppVersion(nameParts: [0], buildNumber: 0);
    }

    final plusIndex = trimmed.indexOf('+');
    final nameRaw = plusIndex >= 0 ? trimmed.substring(0, plusIndex) : trimmed;
    final buildRaw = plusIndex >= 0 ? trimmed.substring(plusIndex + 1) : '';

    return FlutterAppVersion(
      nameParts: _parseNameParts(nameRaw),
      buildNumber: _parseBuildNumber(buildRaw),
    );
  }

  /// Builds from [PackageInfo.version] and [PackageInfo.buildNumber].
  factory FlutterAppVersion.fromPackageInfo({
    required String version,
    required String buildNumber,
  }) {
    return FlutterAppVersion(
      nameParts: _parseNameParts(version.trim().split('+').first),
      buildNumber: _parseBuildNumber(buildNumber),
    );
  }

  String get versionName => nameParts.join('.');
}

/// Compares version **names** only (build metadata after `+` is ignored).
int compareSemver(String a, String b) {
  return _compareNameParts(
    FlutterAppVersion.parse(a).nameParts,
    FlutterAppVersion.parse(b).nameParts,
  );
}

/// Compares Flutter app versions: versionName first, then buildNumber.
int compareFlutterAppVersion(FlutterAppVersion a, FlutterAppVersion b) {
  final nameCmp = _compareNameParts(a.nameParts, b.nameParts);
  if (nameCmp != 0) return nameCmp;
  return a.buildNumber.compareTo(b.buildNumber);
}

int compareFlutterAppVersionStrings(String a, String b) =>
    compareFlutterAppVersion(
      FlutterAppVersion.parse(a),
      FlutterAppVersion.parse(b),
    );

bool isFlutterAppVersionLess(FlutterAppVersion installed, FlutterAppVersion other) =>
    compareFlutterAppVersion(installed, other) < 0;

bool isSemverLess(String installed, String other) =>
    compareSemver(installed, other) < 0;

List<int> _parseNameParts(String version) {
  final core = version.trim().split('-').first;
  if (core.isEmpty) return const [0];
  return core.split('.').map((part) {
    final digits = RegExp(r'^\d+').firstMatch(part)?.group(0);
    return int.tryParse(digits ?? '') ?? 0;
  }).toList();
}

int _parseBuildNumber(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return 0;
  final digits = RegExp(r'^\d+').firstMatch(trimmed)?.group(0);
  return int.tryParse(digits ?? '') ?? 0;
}

int _compareNameParts(List<int> a, List<int> b) {
  final len = a.length > b.length ? a.length : b.length;
  for (var i = 0; i < len; i++) {
    final ai = i < a.length ? a[i] : 0;
    final bi = i < b.length ? b[i] : 0;
    if (ai != bi) return ai.compareTo(bi);
  }
  return 0;
}
