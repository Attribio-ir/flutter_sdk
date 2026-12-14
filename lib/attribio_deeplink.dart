class AttribioDeeplink {
  String deeplink;
  String? referrer;

  AttribioDeeplink(this.deeplink);

  Map<String, String?> get toMap {
    Map<String, String?> deeplinkMap = new Map<String, String?>();

    deeplinkMap['deeplink'] = deeplink;
    if (referrer != null) {
      deeplinkMap['referrer'] = referrer;
    }

    return deeplinkMap;
  }
}
