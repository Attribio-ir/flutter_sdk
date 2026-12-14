class AttribioRemoteTrigger {
  final String label;
  final String payloadJson;

  AttribioRemoteTrigger({
    required this.label,
    required this.payloadJson,
  });

  factory AttribioRemoteTrigger.fromMap(dynamic map) {
    try {
      if (map == null || map is! Map) {
        throw Exception('Input map is null or has unexpected type.');
      }

      final String? label = map['label'];
      final dynamic payloadJson = map['payloadJson'];
      if (label == null) {
        throw Exception('Missing required remote trigger label.');
      }

      return AttribioRemoteTrigger(
        label: label,
        payloadJson: payloadJson is String && payloadJson.isNotEmpty
            ? payloadJson
            : '{}',
      );
    } catch (e) {
      throw Exception(
          '[AttribioFlutter]: Failed to create AttribioRemoteTrigger object from given map object. Details: ' +
              e.toString());
    }
  }
}
