class AppVersionInfo {
  const AppVersionInfo({
    required this.latestVersion,
    required this.minimumVersion,
    required this.forceUpdate,
    required this.storeUrl,
    required this.releaseNotes,
  });

  final String latestVersion;
  final String minimumVersion;
  final bool forceUpdate;
  final String storeUrl;
  final List<String> releaseNotes;

  factory AppVersionInfo.fromJson(Map<String, dynamic> json) {
    final raw = json['version'] is Map<String, dynamic>
        ? json['version'] as Map<String, dynamic>
        : (json['data'] is Map<String, dynamic> ? json['data'] as Map<String, dynamic> : json);

    final notesRaw = raw['releaseNotes'] ?? raw['releaseNotes_en'] ?? raw['releaseNotes_ar'];
    final notes = <String>[];
    if (notesRaw is List) {
      for (final item in notesRaw) {
        if (item is String && item.trim().isNotEmpty) {
          notes.add(item.trim());
        }
      }
    } else if (notesRaw is String && notesRaw.trim().isNotEmpty) {
      notes.add(notesRaw.trim());
    }

    final latest = (raw['latestVersion'] as String?)?.trim();
    final minVer = (raw['minimumVersion'] as String?)?.trim() ?? latest ?? '1.0.0';

    return AppVersionInfo(
      latestVersion: latest != null && latest.isNotEmpty ? latest : '1.0.0',
      minimumVersion: minVer.isNotEmpty ? minVer : '1.0.0',
      forceUpdate: raw['forceUpdate'] == true,
      storeUrl: (raw['storeUrl'] ?? raw['downloadUrl'] as String?)?.trim().isNotEmpty == true
          ? (raw['storeUrl'] ?? raw['downloadUrl'] as String).trim()
          : 'https://play.google.com/store/apps/details?id=com.ensmenu.ens_owner_app',
      releaseNotes: notes,
    );
  }
}

enum AppUpdateKind { none, optional, force }
