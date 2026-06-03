class LicenseHierarchy {
  static const Map<String, int> _levels = {
    'Sin licencia': 0,
    'Licencia de Navegación': 1,
    'Patrón Moto Náutica': 2,
    'PNB': 3,
    'PER': 4,
    'Patrón de Yate': 5,
    'Capitán de Yate': 6,
  };

  static int getLevel(String? licenseType) {
    if (licenseType == null || licenseType.trim().isEmpty) return 0;

    final normalizedInput = _normalize(licenseType);

    for (final entry in _levels.entries) {
      if (_normalize(entry.key) == normalizedInput) {
        return entry.value;
      }
    }
    return 0;
  }

  static String _normalize(String text) {
    return text
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ñ', 'n')
        .trim();
  }

  static bool canSkipperBoat(String? clientLicense, String requiredLicense) {
    return getLevel(clientLicense) >= getLevel(requiredLicense);
  }

  static List<String> get allLicenses => _levels.keys.toList();
}