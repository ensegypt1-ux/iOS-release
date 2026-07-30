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
    final notesRaw = json['releaseNotes'];
    final notes = <String>[];
    if (notesRaw is List) {
      for (final item in notesRaw) {
        if (item is String && item.trim().isNotEmpty) {
          notes.add(item.trim());
        }
      }
    }

    return AppVersionInfo(
      latestVersion: (json['latestVersion'] as String?)?.trim().isNotEmpty == true
          ? (json['latestVersion'] as String).trim()
          : '1.0.0',
      minimumVersion:
          (json['minimumVersion'] as String?)?.trim().isNotEmpty == true
          ? (json['minimumVersion'] as String).trim()
          : '1.0.0',
      forceUpdate: json['forceUpdate'] == true,
      storeUrl: (json['storeUrl'] as String?)?.trim().isNotEmpty == true
          ? (json['storeUrl'] as String).trim()
          : 'https://play.google.com/store/apps/details?id=com.ensmenu.ens_owner_app',
      releaseNotes: notes,
    );
  }
}

enum AppUpdateKind { none, optional, force }
