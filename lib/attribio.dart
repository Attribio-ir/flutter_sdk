import 'dart:async';

import 'package:attribio_sdk/attribio_attribution.dart';
import 'package:attribio_sdk/attribio_config.dart';
import 'package:attribio_sdk/attribio_event_failure.dart';
import 'package:attribio_sdk/attribio_event_success.dart';
import 'package:attribio_sdk/attribio_remote_trigger.dart';
import 'package:attribio_sdk/attribio_session_failure.dart';
import 'package:attribio_sdk/attribio_session_success.dart';
import 'package:attribio_sdk/attribio_third_party_sharing_result.dart';
import 'package:attribio_sdk/attribio_deeplink.dart';

import 'package:flutter/services.dart';
import 'package:meta/meta.dart';

class Attribio {
  static const String _sdkPrefix = 'flutter5.8.0';
  static const MethodChannel _channel =
      const MethodChannel('com.attribio.sdk/api');
  static const String _attributionCallbackName = 'ykt-attribution-changed';
  static const String _sessionSuccessCallbackName = 'ykt-session-success';
  static const String _sessionFailureCallbackName = 'ykt-session-failure';
  static const String _eventSuccessCallbackName = 'ykt-event-success';
  static const String _eventFailureCallbackName = 'ykt-event-failure';
  static const String _deferredDeeplinkCallbackName = 'ykt-deferred-deeplink';
  static const String _directDeeplinkCallbackName = 'ykt-direct-deeplink';
  static const String _remoteTriggerCallbackName = 'ykt-remote-trigger';
  static const String _skanUpdatedCallbackName = 'ykt-skan-updated';
  static const String _thirdPartySharingSettingsChangedCallbackName =
      'ykt-third-party-sharing-settings-changed';

  static bool _isMethodCallHandlerInitialized = false;
  static AttributionCallback? _attributionCallback;
  static SessionSuccessCallback? _sessionSuccessCallback;
  static SessionFailureCallback? _sessionFailureCallback;
  static EventSuccessCallback? _eventSuccessCallback;
  static EventFailureCallback? _eventFailureCallback;
  static DeferredDeeplinkCallback? _deferredDeeplinkCallback;
  static SkanUpdatedCallback? _skanUpdatedCallback;
  static DirectDeeplinkCallback? _directDeeplinkCallback;
  static RemoteTriggerCallback? _remoteTriggerCallback;
  static ThirdPartySharingSettingsChangedCallback?
      _thirdPartySharingSettingsChangedCallback;

  // common

  static void initSdk(AttribioConfig config) {
    _initMethodCallHandler();
    _setSdkCallbacks(config);
    config.sdkPrefix = _sdkPrefix;
    _channel.invokeMethod('initSdk', config.toMap);
  }

  static void _setSdkCallbacks(AttribioConfig config) {
    _attributionCallback = config.attributionCallback;
    _sessionSuccessCallback = config.sessionSuccessCallback;
    _sessionFailureCallback = config.sessionFailureCallback;
    _eventSuccessCallback = config.eventSuccessCallback;
    _eventFailureCallback = config.eventFailureCallback;
    _deferredDeeplinkCallback = config.deferredDeeplinkCallback;
    _directDeeplinkCallback = config.directDeeplinkCallback;
    _remoteTriggerCallback = config.remoteTriggerCallback;
    _skanUpdatedCallback = config.skanUpdatedCallback;
    _thirdPartySharingSettingsChangedCallback =
        config.thirdPartySharingSettingsChangedCallback;
  }

  static void _initMethodCallHandler() {
    if (_isMethodCallHandlerInitialized) {
      return;
    }

    _channel.setMethodCallHandler((MethodCall call) async {
      try {
        switch (call.method) {
          case _attributionCallbackName:
            if (_attributionCallback != null) {
              AttribioAttribution attribution =
                  AttribioAttribution.fromMap(call.arguments);
              _attributionCallback!(attribution);
            }
            break;
          case _sessionSuccessCallbackName:
            if (_sessionSuccessCallback != null) {
              AttribioSessionSuccess sessionSuccess =
                  AttribioSessionSuccess.fromMap(call.arguments);
              _sessionSuccessCallback!(sessionSuccess);
            }
            break;
          case _sessionFailureCallbackName:
            if (_sessionFailureCallback != null) {
              AttribioSessionFailure sessionFailure =
                  AttribioSessionFailure.fromMap(call.arguments);
              _sessionFailureCallback!(sessionFailure);
            }
            break;
          case _eventSuccessCallbackName:
            if (_eventSuccessCallback != null) {
              AttribioEventSuccess eventSuccess =
                  AttribioEventSuccess.fromMap(call.arguments);
              _eventSuccessCallback!(eventSuccess);
            }
            break;
          case _eventFailureCallbackName:
            if (_eventFailureCallback != null) {
              AttribioEventFailure eventFailure =
                  AttribioEventFailure.fromMap(call.arguments);
              _eventFailureCallback!(eventFailure);
            }
            break;
          case _deferredDeeplinkCallbackName:
            if (_deferredDeeplinkCallback != null) {
              String? deeplink = call.arguments['deeplink'];
              _deferredDeeplinkCallback!(deeplink);
            }
            break;
          case _directDeeplinkCallbackName:
            String? deeplink = call.arguments['deeplink'];
            _onDirectDeeplinkReceived(deeplink);
            break;
          case _remoteTriggerCallbackName:
            if (_remoteTriggerCallback != null) {
              AttribioRemoteTrigger remoteTrigger =
                  AttribioRemoteTrigger.fromMap(call.arguments);
              _remoteTriggerCallback!(remoteTrigger);
            }
            break;
          case _skanUpdatedCallbackName:
            if (_skanUpdatedCallback != null) {
              _skanUpdatedCallback!(Map<String, String>.from(call.arguments));
            }
            break;
          case _thirdPartySharingSettingsChangedCallbackName:
            if (_thirdPartySharingSettingsChangedCallback != null) {
              AttribioThirdPartySharingResult thirdPartySharingResult =
                  AttribioThirdPartySharingResult.fromMap(call.arguments);
              _thirdPartySharingSettingsChangedCallback!(
                  thirdPartySharingResult);
            }
            break;
          default:
            throw new UnsupportedError(
                '[AttribioFlutter]: Received unknown native method: ${call.method}');
        }
      } catch (e) {
        print(e.toString());
      }
    });

    _isMethodCallHandlerInitialized = true;
  }

  static void _onDirectDeeplinkReceived(String? deeplink) {
    if (_directDeeplinkCallback != null) {
      _directDeeplinkCallback!(deeplink);
    }
  }

  /// Records a page view for a screen or route.
  static void trackPageView(String pageName) {
    _channel.invokeMethod('trackPageView', {'pageName': pageName});
  }

  /// Records a custom event using the ID configured in Attribio.
  static void trackCustomEvent(String eventId) {
    _channel.invokeMethod('trackCustomEvent', {'eventId': eventId});
  }

  /// Records an analytics event with optional string fields on Android.
  static void trackAnalyticsEvent(String tagId,
      [Map<String, String> fields = const {}]) {
    _channel.invokeMethod(
        'trackAnalyticsEvent', {'tagId': tagId, 'fields': fields});
  }

  static void processDeeplink(AttribioDeeplink deeplink) {
    _channel.invokeMethod('processDeeplink', deeplink.toMap);
  }

  static Future<String?> processAndResolveDeeplink(AttribioDeeplink deeplink) async {
    final resolvedLink = 
      await _channel.invokeMethod('processAndResolveDeeplink', deeplink.toMap);
    return resolvedLink;
  }

  static void gdprForgetMe() {
    _channel.invokeMethod('gdprForgetMe');
  }

  static void enable() {
    _channel.invokeMethod('enable');
  }

  static void disable() {
    _channel.invokeMethod('disable');
  }

  static void switchToOfflineMode() {
    _channel.invokeMethod('switchToOfflineMode');
  }

  static void switchBackToOnlineMode() {
    _channel.invokeMethod('switchBackToOnlineMode');
  }

  static void endFirstSessionDelay() {
    _channel.invokeMethod('endFirstSessionDelay');
  }

  static void enableCoppaComplianceInDelay() {
    _channel.invokeMethod('enableCoppaComplianceInDelay');
  }

  static void disableCoppaComplianceInDelay() {
    _channel.invokeMethod('disableCoppaComplianceInDelay');
  }

  static void setExternalDeviceIdInDelay(String externalDeviceId) {
    _channel.invokeMethod('setExternalDeviceIdInDelay',{'externalDeviceId': externalDeviceId});
  }

  static Future<bool> isEnabled() async {
    final bool isEnabled = await _channel.invokeMethod('isEnabled');
    return isEnabled;
  }

  static Future<String?> getAdid() async {
    final String? adid = await _channel.invokeMethod('getAdid');
    return adid;
  }

  static Future<String?> getAdidWithTimeout(int timeoutInMilliseconds) async {
    final String? adid = await _channel.invokeMethod('getAdidWithTimeout', {'timeoutInMilliseconds': timeoutInMilliseconds});
    return adid;
  }

  static Future<AttribioAttribution> getAttribution() async {
    final dynamic attributionMap =
        await _channel.invokeMethod('getAttribution');
    return AttribioAttribution.fromMap(attributionMap);
  }

  static Future<AttribioAttribution?> getAttributionWithTimeout(int timeoutInMilliseconds) async {
    final dynamic attributionMap =
        await _channel.invokeMethod('getAttributionWithTimeout', {'timeoutInMilliseconds': timeoutInMilliseconds});
    if (attributionMap == null) {
      return null;
    }
    return AttribioAttribution.fromMap(attributionMap);
  }

  static Future<String?> getLastDeeplink() async {
    final String? deeplink = await _channel.invokeMethod('getLastDeeplink');
    return deeplink;
  }

  static Future<AttribioThirdPartySharingResult?>
      getThirdPartySharingSettingsWithTimeout(
          int timeoutInMilliseconds) async {
    final dynamic thirdPartySharingResultMap = await _channel.invokeMethod(
        'getThirdPartySharingSettingsWithTimeout',
        {'timeoutInMilliseconds': timeoutInMilliseconds});
    if (thirdPartySharingResultMap == null) {
      return null;
    }
    return AttribioThirdPartySharingResult.fromMap(thirdPartySharingResultMap);
  }

  static Future<String> getSdkVersion() async {
    final String sdkVersion = await _channel.invokeMethod('getSdkVersion');
    return _sdkPrefix + '@' + sdkVersion;
  }

  // ios only

  static Future<num> requestAppTrackingAuthorization() async {
    final num status = await _channel
        .invokeMethod('requestAppTrackingAuthorization');
    return status;
  }

  static Future<String?> updateSkanConversionValue(int conversionValue, String coarseValue, bool lockWindow) async {
    final String? error = await _channel.invokeMethod('updateSkanConversionValue', {
      'conversionValue': conversionValue,
      'coarseValue': coarseValue,
      'lockWindow': lockWindow
    });
    return error;
  }

  static Future<String?> getIdfa() async {
    final String? idfa = await _channel.invokeMethod('getIdfa');
    return idfa;
  }

  static Future<String?> getIdfv() async {
    final String? idfv = await _channel.invokeMethod('getIdfv');
    return idfv;
  }

  static Future<int> getAppTrackingAuthorizationStatus() async {
    final int authorizationStatus =
        await _channel.invokeMethod('getAppTrackingAuthorizationStatus');
    return authorizationStatus;
  }

  // android only

  static void enablePlayStoreKidsComplianceInDelay() {
    _channel.invokeMethod('enablePlayStoreKidsComplianceInDelay');
  }

  static void disablePlayStoreKidsComplianceInDelay() {
    _channel.invokeMethod('disablePlayStoreKidsComplianceInDelay');
  }

  static Future<String?> getAmazonAdId() async {
    final String? amazonAdId = await _channel.invokeMethod('getAmazonAdId');
    return amazonAdId;
  }

  static Future<String?> getGoogleAdId() async {
    final String? googleAdId = await _channel.invokeMethod('getGoogleAdId');
    return googleAdId;
  }

  // for testing purposes only, do not use in production!

  @visibleForTesting
  static void onResume() {
    _channel.invokeMethod('onResume');
  }

  @visibleForTesting
  static void onPause() {
    _channel.invokeMethod('onPause');
  }

  @visibleForTesting
  static void setTestOptions(final dynamic testOptions) {
    _channel.invokeMethod('setTestOptions', testOptions);
  }
}
