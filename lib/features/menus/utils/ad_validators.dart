/// Mirrors web `advertisementSchema.ts`.
String? validateAdRequired(String? value, String message) {
  if (value == null || value.trim().isEmpty) return message;
  return null;
}

String? validateAdLinkUrl(String? value, String invalidMsg) {
  if (value == null || value.trim().isEmpty) return null;
  final t = value.trim();
  final uri = Uri.tryParse(t);
  if (uri == null || !uri.hasScheme || !uri.hasAuthority) return invalidMsg;
  return null;
}

const adImageMaxBytes = 2 * 1024 * 1024;
const adImageTypes = {'image/png', 'image/jpeg', 'image/jpg', 'image/webp'};

bool isAdFormValid({
  required String titleAr,
  required String titleEn,
  required String contentAr,
  required String contentEn,
  required String linkUrl,
  required String linkInvalidMsg,
  required bool hasImage,
}) {
  if (!hasImage) return false;
  if (titleAr.trim().isEmpty) return false;
  if (titleEn.trim().isEmpty) return false;
  if (contentAr.trim().isEmpty) return false;
  if (contentEn.trim().isEmpty) return false;
  if (validateAdLinkUrl(linkUrl, linkInvalidMsg) != null) return false;
  return true;
}
