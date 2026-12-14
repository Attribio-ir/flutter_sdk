class AttribioEventFailure {
  final String? message;
  final String? timestamp;
  final String? adid;
  final String? eventToken;
  final String? callbackId;
  final String? jsonResponse;
  final bool? willRetry;

  AttribioEventFailure({
    this.message,
    this.timestamp,
    this.adid,
    this.eventToken,
    this.callbackId,
    this.jsonResponse,
    this.willRetry,
  });

  factory AttribioEventFailure.fromMap(dynamic map) {
    try {
      return AttribioEventFailure(
        message: map['message'],
        timestamp: map['timestamp'],
        adid: map['adid'],
        eventToken: map['eventToken'],
        callbackId: map['callbackId'],
        jsonResponse: map['jsonResponse'],
        willRetry: map['willRetry']?.toString().toLowerCase() == 'true',
      );
    } catch (e) {
      throw Exception(
          '[AttribioFlutter]: Failed to create AttribioEventFailure object from given map object. Details: ' +
              e.toString());
    }
  }
}
