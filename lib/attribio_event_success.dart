class AttribioEventSuccess {
  final String? message;
  final String? timestamp;
  final String? adid;
  final String? eventToken;
  final String? callbackId;
  final String? jsonResponse;

  AttribioEventSuccess({
    this.message,
    this.timestamp,
    this.adid,
    this.eventToken,
    this.callbackId,
    this.jsonResponse,
  });

  factory AttribioEventSuccess.fromMap(dynamic map) {
    try {
      return AttribioEventSuccess(
        message: map['message'],
        timestamp: map['timestamp'],
        adid: map['adid'],
        eventToken: map['eventToken'],
        callbackId: map['callbackId'],
        jsonResponse: map['jsonResponse'],
      );
    } catch (e) {
      throw Exception(
          '[AttribioFlutter]: Failed to create AttribioEventSuccess object from given map object. Details: ' +
              e.toString());
    }
  }
}
