class AttribioSessionSuccess {
  final String? message;
  final String? timestamp;
  final String? adid;
  final String? jsonResponse;

  AttribioSessionSuccess({
    this.message,
    this.timestamp,
    this.adid,
    this.jsonResponse,
  });

  factory AttribioSessionSuccess.fromMap(dynamic map) {
    try {
      return AttribioSessionSuccess(
        message: map['message'],
        timestamp: map['timestamp'],
        adid: map['adid'],
        jsonResponse: map['jsonResponse'],
      );
    } catch (e) {
      throw Exception(
          '[AttribioFlutter]: Failed to create AttribioSessionSuccess object from given map object. Details: ' +
              e.toString());
    }
  }
}
