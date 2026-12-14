class AttribioSessionFailure {
  final String? message;
  final String? timestamp;
  final String? adid;
  final String? jsonResponse;
  final bool? willRetry;

  AttribioSessionFailure({
    this.message,
    this.timestamp,
    this.adid,
    this.jsonResponse,
    this.willRetry,
  });

  factory AttribioSessionFailure.fromMap(dynamic map) {
    try {
      return AttribioSessionFailure(
        message: map['message'],
        timestamp: map['timestamp'],
        adid: map['adid'],
        jsonResponse: map['jsonResponse'],
        willRetry: map['willRetry']?.toString().toLowerCase() == 'true',
      );
    } catch (e) {
      throw Exception(
          '[AttribioFlutter]: Failed to create AttribioSessionFailure object from given map object. Details: ' +
              e.toString());
    }
  }
}
