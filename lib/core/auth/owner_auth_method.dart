/// How the current owner session was established on this device.
enum OwnerAuthMethod {
  email,
  google,
  apple;

  static OwnerAuthMethod? tryParse(String? raw) {
    switch (raw?.trim().toLowerCase()) {
      case 'email':
        return OwnerAuthMethod.email;
      case 'google':
        return OwnerAuthMethod.google;
      case 'apple':
        return OwnerAuthMethod.apple;
      default:
        return null;
    }
  }

  String get storageValue => name;
}
