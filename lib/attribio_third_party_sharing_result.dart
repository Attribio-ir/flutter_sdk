class AttribioThirdPartySharingResult {
  final String thirdPartySharingSettingsJson;

  AttribioThirdPartySharingResult({
    required this.thirdPartySharingSettingsJson,
  });

  factory AttribioThirdPartySharingResult.fromMap(dynamic map) {
    try {
      if (map == null || map is! Map) {
        throw Exception('Input map is null or has unexpected type.');
      }

      final dynamic settingsJson = map['thirdPartySharingSettingsJson'];

      return AttribioThirdPartySharingResult(
        thirdPartySharingSettingsJson:
            settingsJson is String && settingsJson.isNotEmpty
                ? settingsJson
                : '{}',
      );
    } catch (e) {
      throw Exception(
          '[AttribioFlutter]: Failed to create AttribioThirdPartySharingResult object from given map object. Details: ' +
              e.toString());
    }
  }
}
